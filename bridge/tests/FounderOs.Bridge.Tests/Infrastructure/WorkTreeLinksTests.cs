using System.Diagnostics;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary>Bağ içeren proje klasöründe git adımı koşmaz (P0 B4, 1. dilim). Kanarya, projenin dışındaki ayrı bir geçici klasördedir.</summary>
[Collection(ChildProcessProbe.CollectionName)]
public sealed class WorkTreeLinksTests : IDisposable
{
    private const string Prefix = "Proje klasöründe bağ bulundu; git işlemi yapılmadı: ";
    private const string Link = "dizin ya da sembolik bağ";
    private const string Canary = "CANARY-proje-disi\n";
    private static readonly CancellationToken Ct = CancellationToken.None;
    private static readonly string[] ChangingCommands = ["add", "switch", "merge", "commit"];

    private readonly TempDir _tmp = new("links");
    private readonly TempDir _outside = new("links-outside");
    private readonly GitCliClient _git = new(TestJobs.Shared);

    public WorkTreeLinksTests() => File.WriteAllText(CanaryFile, Canary);

    public void Dispose()
    {
        _git.Dispose();
        _tmp.Dispose();
        _outside.Dispose();
    }

    private string Repo => _tmp.Combine("repo");

    private string CanaryFile => _outside.Combine("kanarya.txt");

    private string InRepo(string relative) => Path.Combine(Repo, relative.Replace('/', Path.DirectorySeparatorChar));

    private void Write(string relative, string text)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(InRepo(relative))!);
        File.WriteAllText(InRepo(relative), text);
    }

    private async Task InitWithFirstCommit()
    {
        await _git.InitAsync(Repo, Ct);
        Write(".gitignore", "build/\n");
        Write("lib/a.txt", "a\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: first", Ct));
    }

    /// <summary>`dal` dalı <paramref name="relative"/> dosyasını (yok sayılsa da) taşır; sonunda `main`'e dönülür.</summary>
    private async Task BranchWithFile(string relative)
    {
        await _git.CreateBranchAsync(Repo, "dal", Ct);
        Write(relative, "dal\n");
        GitRaw.Run(Repo, "add", "-f", "--", relative);
        GitRaw.Run(Repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "-m", "feat: dal");
        await _git.CheckoutAsync(Repo, "main", Ct);
    }

    /// <summary>Klasöre bağ: Windows'ta dizin bağlantısı (ayrıcalık istemez), başka yerde sembolik bağ.</summary>
    private static void LinkFolder(string link, string target)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(link)!);
        if (OperatingSystem.IsWindows())
        {
            MkLink("/J", link, target);
        }
        else
        {
            Directory.CreateSymbolicLink(link, target);
        }
        Assert.True(File.GetAttributes(link).HasFlag(FileAttributes.ReparsePoint));
    }

    private static void MkLink(string kind, string link, string target)
    {
        using var process = Process.Start(new ProcessStartInfo("cmd.exe")
        {
            Arguments = $"/d /c mklink {kind} \"{link}\" \"{target}\"",
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            CreateNoWindow = true,
        })!;
        Assert.True(process.WaitForExit(5000));
        Assert.True(process.ExitCode == 0, process.StandardError.ReadToEnd());
    }

    private string State() => string.Join("\n---\n",
        GitRaw.Run(Repo, "for-each-ref"),
        GitRaw.Run(Repo, "symbolic-ref", "HEAD"),
        GitRaw.Run(Repo, "ls-files", "-s"),
        GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all"));

    /// <summary>Çağrı reddedilir; değiştiren git komutu koşmaz, depo ve kanarya aynı kalır, ileti dışarıyı anlatmaz.</summary>
    private async Task<string> Refused(Func<Task> action)
    {
        var state = State();
        var calls = new List<string[]>();
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) =>
        {
            calls.Add(args);
            return real(dir, args, ct);
        };
        GitException ex;
        try
        {
            ex = await Assert.ThrowsAsync<GitException>(action);
        }
        finally
        {
            _git.Exec = real;
        }
        Assert.DoesNotContain(calls, args => args.Intersect(ChangingCommands).Any());
        Assert.Equal(state, State());
        Assert.Equal(Canary, File.ReadAllText(CanaryFile));
        Assert.DoesNotContain(Path.GetFileName(_outside.Path), ex.Message);
        Assert.DoesNotContain("kanarya", ex.Message);
        Assert.DoesNotContain("CANARY", ex.Message);
        return ex.Message;
    }

    private void AssertCanaryNeverCommitted() =>
        Assert.DoesNotContain("CANARY", GitRaw.Run(Repo, "log", "--all", "-p", "--format=%s"));

    [Fact]
    public async Task Commit_with_a_linked_folder_is_refused_until_the_link_is_removed()
    {
        await InitWithFirstCommit();
        Write("lib/b.txt", "b\n");
        LinkFolder(InRepo("lib/bag"), _outside.Path);

        var message = await Refused(() => _git.CommitAllAsync(Repo, "feat: b", Ct));

        Assert.Equal($"{Prefix}lib/bag ({Link})", message);
        Directory.Delete(InRepo("lib/bag"));
        Assert.True(await _git.CommitAllAsync(Repo, "feat: b", Ct));
        AssertCanaryNeverCommitted();
        Assert.Equal(Canary, File.ReadAllText(CanaryFile));
    }

    [WindowsFact("sabit bağ sayısı yalnız Windows'ta denetlenir")]
    public async Task Commit_with_a_hard_link_is_refused_until_the_link_is_removed()
    {
        await InitWithFirstCommit();
        MkLink("/H", InRepo("lib/sabit.txt"), CanaryFile);

        var message = await Refused(() => _git.CommitAllAsync(Repo, "feat: b", Ct));

        Assert.Equal($"{Prefix}lib/sabit.txt (sabit bağ)", message);
        File.Delete(InRepo("lib/sabit.txt"));
        Assert.False(await _git.CommitAllAsync(Repo, "feat: b", Ct));
        AssertCanaryNeverCommitted();
        Assert.Equal(Canary, File.ReadAllText(CanaryFile));
    }

    [Fact]
    public async Task Checkout_does_not_delete_through_a_link_that_replaced_a_tracked_folder()
    {
        await InitWithFirstCommit();
        await BranchWithFile("ozellik/kanarya.txt");
        await _git.CheckoutAsync(Repo, "dal", Ct);
        Directory.Move(InRepo("ozellik"), _tmp.Combine("asil"));
        LinkFolder(InRepo("ozellik"), _outside.Path);

        var message = await Refused(() => _git.CheckoutAsync(Repo, "main", Ct));

        Assert.Equal($"{Prefix}ozellik ({Link})", message);
        Directory.Delete(InRepo("ozellik"));
        Directory.Move(_tmp.Combine("asil"), InRepo("ozellik"));
        await _git.CheckoutAsync(Repo, "main", Ct);
        Assert.Equal("main", await _git.CurrentBranchAsync(Repo, Ct));
        Assert.Equal(Canary, File.ReadAllText(CanaryFile));
    }

    [Fact]
    public async Task Create_branch_and_merge_are_refused_with_a_link()
    {
        await InitWithFirstCommit();
        await BranchWithFile("lib/b.txt");
        LinkFolder(InRepo("bag"), _outside.Path);

        Assert.Equal($"{Prefix}bag ({Link})", await Refused(() => _git.CreateBranchAsync(Repo, "yeni", Ct)));
        Assert.Equal($"{Prefix}bag ({Link})", await Refused(() => _git.MergeNoFfAsync(Repo, "dal", "merge: dal", Ct)));

        Directory.Delete(InRepo("bag"));
        await _git.MergeNoFfAsync(Repo, "dal", "merge: dal", Ct);
        await _git.CreateBranchAsync(Repo, "yeni", Ct);
        Assert.True(File.Exists(InRepo("lib/b.txt")));
    }

    [Fact]
    public async Task Linked_git_folder_is_refused()
    {
        await InitWithFirstCommit();
        Write("lib/b.txt", "b\n");
        Directory.Move(InRepo(".git"), _outside.Combine("gitdir"));
        LinkFolder(InRepo(".git"), _outside.Combine("gitdir"));

        Assert.Equal($"{Prefix}.git ({Link})", await Refused(() => _git.CommitAllAsync(Repo, "feat: b", Ct)));
    }

    [Fact]
    public async Task Message_keeps_spaces_and_turkish_letters_in_the_path()
    {
        await InitWithFirstCommit();
        LinkFolder(InRepo("çizim dosyası/ığüşö bağ"), _outside.Path);

        Assert.Equal($"{Prefix}çizim dosyası/ığüşö bağ ({Link})", await Refused(() => _git.CommitAllAsync(Repo, "feat: b", Ct)));
    }

    [Fact]
    public async Task Message_lists_five_paths_and_counts_the_rest()
    {
        await InitWithFirstCommit();
        for (var i = 1; i <= 6; i++)
        {
            LinkFolder(InRepo($"b{i}"), _outside.Path);
        }

        Assert.Equal(
            Prefix + string.Join(", ", Enumerable.Range(1, 5).Select(i => $"b{i} ({Link})")) + " ve 1 yol daha",
            await Refused(() => _git.CommitAllAsync(Repo, "feat: b", Ct)));
    }

    [Fact]
    public async Task Link_in_an_ignored_folder_blocks_nothing_when_no_branch_has_files_there()
    {
        await InitWithFirstCommit();
        await BranchWithFile("lib/b.txt");
        LinkFolder(InRepo("build/cikti"), _outside.Path);
        Write("lib/c.txt", "c\n");

        Assert.True(await _git.CommitAllAsync(Repo, "feat: c", Ct));
        await _git.CheckoutAsync(Repo, "dal", Ct);
        await _git.CheckoutAsync(Repo, "main", Ct);
        await _git.MergeNoFfAsync(Repo, "dal", "merge: dal", Ct);

        AssertCanaryNeverCommitted();
        Assert.Equal([CanaryFile], Directory.GetFiles(_outside.Path));
        Assert.Equal(Canary, File.ReadAllText(CanaryFile));
    }

    [Fact]
    public async Task Link_in_an_ignored_folder_is_refused_when_the_target_branch_has_files_there()
    {
        await InitWithFirstCommit();
        await BranchWithFile("build/cikti/x.txt");
        // Aynı adlı etiket denetimi yanıltmaz: dalın ağacı okunur.
        GitRaw.Run(Repo, "tag", "dal", "main");
        LinkFolder(InRepo("build/cikti"), _outside.Path);

        Assert.Equal($"{Prefix}build/cikti ({Link})", await Refused(() => _git.CheckoutAsync(Repo, "dal", Ct)));

        GitRaw.Run(Repo, "tag", "-d", "dal");
        Assert.Equal($"{Prefix}build/cikti ({Link})", await Refused(() => _git.MergeNoFfAsync(Repo, "dal", "merge: dal", Ct)));
        Assert.Equal([CanaryFile], Directory.GetFiles(_outside.Path));
    }

    /// <summary>Çıktıdaki `|` NUL yerine geçer.</summary>
    [Theory]
    [InlineData("ls-files", 128, "")]
    [InlineData("ls-files", 0, "lib/a.txt")]
    [InlineData("ls-files", 0, "lib/a.txt||")]
    [InlineData("ls-tree", 128, "")]
    [InlineData("ls-tree", 0, "lib/a.txt")]
    [InlineData("ls-tree", 0, "../a.txt|")]
    public async Task Unreadable_path_list_stops_before_the_git_step(string command, int exit, string output)
    {
        await InitWithFirstCommit();
        await BranchWithFile("lib/b.txt");
        Write("lib/c.txt", "c\n");
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) => args[0] == command ? Task.FromResult((exit, output.Replace('|', '\0'), "")) : real(dir, args, ct);

        if (command == "ls-files")
        {
            await Refused(() => _git.CommitAllAsync(Repo, "feat: c", Ct));
        }
        await Refused(() => _git.CreateBranchAsync(Repo, "yeni", Ct));
        await Refused(() => _git.CheckoutAsync(Repo, "dal", Ct));
        await Refused(() => _git.MergeNoFfAsync(Repo, "dal", "merge: dal", Ct));
    }

    [Fact]
    public async Task Deleted_tracked_files_are_not_a_violation()
    {
        await InitWithFirstCommit();
        Write("eski/b.txt", "b\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: b", Ct));
        File.Delete(InRepo("lib/a.txt"));
        Directory.Delete(InRepo("eski"), recursive: true);

        Assert.True(await _git.CommitAllAsync(Repo, "chore: sil", Ct));

        Assert.Equal(".gitignore", GitRaw.Run(Repo, "ls-files").Trim());
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public async Task Nested_repository_does_not_block_the_scan_but_a_link_to_one_does()
    {
        await InitWithFirstCommit();
        Directory.CreateDirectory(InRepo("ic"));
        GitRaw.Run(InRepo("ic"), "init", "-q");
        Assert.Contains("ic/", GitRaw.Run(Repo, "ls-files", "--others", "--exclude-standard"));
        await _git.CreateBranchAsync(Repo, "yeni", Ct);

        Directory.Move(InRepo("ic"), _outside.Combine("depo"));
        LinkFolder(InRepo("ic"), _outside.Combine("depo"));
        Assert.Equal($"{Prefix}ic ({Link})", await Refused(() => _git.CheckoutAsync(Repo, "main", Ct)));
    }
}
