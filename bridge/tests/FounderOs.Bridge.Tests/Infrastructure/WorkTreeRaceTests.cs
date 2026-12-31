using System.Diagnostics;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary>
/// Tarama ile `add` arasında değişen dosya commit'e girmez (P0 B4, T4). Değişiklik, `Exec` dikişiyle ilk `add`'den hemen önce
/// yapılır. Kanarya, projenin dışındaki ayrı bir geçici klasördedir.
/// </summary>
[Collection(ChildProcessProbe.CollectionName)]
public sealed class WorkTreeRaceTests : IDisposable
{
    private const int Repeats = 20;
    private const string LinkedPrefix = "Proje klasöründe bağ bulundu; git işlemi yapılmadı: ";
    private const string ChangedPrefix = "Dosyalar commit sırasında değişti; commit atılmadı: ";
    private const string Canary = "CANARY-proje-disi\n";
    private static readonly CancellationToken Ct = CancellationToken.None;

    private readonly TempDir _tmp = new("race");
    private readonly TempDir _outside = new("race-outside");
    private readonly GitCliClient _git = new(TestJobs.Shared);
    private readonly List<string[]> _calls = [];

    public WorkTreeRaceTests()
    {
        File.WriteAllText(_outside.Combine("a.txt"), Canary);
        File.WriteAllText(_outside.Combine("b.txt"), Canary);
    }

    public void Dispose()
    {
        _git.Dispose();
        _tmp.Dispose();
        _outside.Dispose();
    }

    private string Repo => _tmp.Combine("repo");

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

    private void RawCommit(params string[] paths)
    {
        GitRaw.Run(Repo, ["add", "-f", "--", .. paths]);
        GitRaw.Run(Repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "-m", "chore: elle");
    }

    private string Head() => GitRaw.Run(Repo, "rev-parse", "HEAD").Trim();

    /// <summary>Son commit'in (durum, yol) satırları, yola göre değil metne göre sıralı.</summary>
    private string[] LastCommit() => Sorted(GitRaw.Run(Repo, "show", "--format=", "--name-status", "--no-renames", "HEAD")
        .Split('\n', StringSplitOptions.RemoveEmptyEntries));

    private static string[] Sorted(params string[] lines) => [.. lines.Order(StringComparer.Ordinal)];

    private static bool IsAdd(string[] args) => args.Contains("add");

    private string[][] Adds(string mode) => [.. _calls.Where(a => IsAdd(a) && a.Contains(mode))];

    /// <summary>Çağrıları kaydeder; ilk `add`'den hemen önce <paramref name="beforeAdd"/>, `add`'lerden sonraki ilk komuttan önce <paramref name="afterAdd"/> koşar.</summary>
    private async Task<T> Watched<T>(Func<Task<T>> action, Action? beforeAdd = null, Action? afterAdd = null)
    {
        _calls.Clear();
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) =>
        {
            if (IsAdd(args))
            {
                beforeAdd?.Invoke();
                beforeAdd = null;
            }
            else if (_calls.Any(IsAdd))
            {
                afterAdd?.Invoke();
                afterAdd = null;
            }
            _calls.Add(args);
            return real(dir, args, ct);
        };
        try
        {
            return await action();
        }
        finally
        {
            _git.Exec = real;
        }
    }

    private Task<bool> Commit(Action? beforeAdd = null, Action? afterAdd = null) =>
        Watched(() => _git.CommitAllAsync(Repo, "feat: b", Ct), beforeAdd, afterAdd);

    /// <summary>Commit reddedilir: `commit` koşmaz, `HEAD` aynı kalır, ileti bağın hedefini ve kanaryayı taşımaz.</summary>
    private async Task<string> Refused(Action? beforeAdd = null, Action? afterAdd = null)
    {
        var head = Head();
        var ex = await Assert.ThrowsAsync<GitException>(() => Commit(beforeAdd, afterAdd));
        Assert.DoesNotContain(_calls, a => a.Contains("commit"));
        Assert.Equal(head, Head());
        Assert.DoesNotContain(Path.GetFileName(_outside.Path), ex.Message);
        Assert.DoesNotContain("CANARY", ex.Message);
        return ex.Message;
    }

    private void AssertCanaryUntouched()
    {
        Assert.DoesNotContain("CANARY", GitRaw.Run(Repo, "log", "--all", "-p", "--format=%s"));
        Assert.Equal(Canary, File.ReadAllText(_outside.Combine("a.txt")));
        Assert.Equal(Canary, File.ReadAllText(_outside.Combine("b.txt")));
        Assert.Equal(2, Directory.GetFileSystemEntries(_outside.Path).Length);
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

    /// <summary>`lib` klasörünün yerine dışarıyı gösteren bağ: Windows'ta dizin bağlantısı, başka yerde sembolik bağ.</summary>
    private void SwapFolder()
    {
        Directory.Move(InRepo("lib"), _tmp.Combine("asil"));
        if (OperatingSystem.IsWindows())
        {
            MkLink("/J", InRepo("lib"), _outside.Path);
        }
        else
        {
            Directory.CreateSymbolicLink(InRepo("lib"), _outside.Path);
        }
    }

    private void RestoreFolder()
    {
        Directory.Delete(InRepo("lib"));
        Directory.Move(_tmp.Combine("asil"), InRepo("lib"));
    }

    /// <summary>`lib/a.txt` yerine dışarıdaki dosyaya bağ: Windows'ta sabit bağ, başka yerde sembolik bağ.</summary>
    private void SwapFile()
    {
        File.Move(InRepo("lib/a.txt"), _tmp.Combine("asil.txt"));
        if (OperatingSystem.IsWindows())
        {
            MkLink("/H", InRepo("lib/a.txt"), _outside.Combine("a.txt"));
        }
        else
        {
            File.CreateSymbolicLink(InRepo("lib/a.txt"), _outside.Combine("a.txt"));
        }
    }

    private void RestoreFile()
    {
        File.Delete(InRepo("lib/a.txt"));
        File.Move(_tmp.Combine("asil.txt"), InRepo("lib/a.txt"));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Folder_replaced_by_a_link_after_the_scan_is_never_committed(bool reverted)
    {
        await InitWithFirstCommit();
        for (var i = 0; i < Repeats; i++)
        {
            Write("lib/a.txt", $"a{i}\n");
            Write("lib/b.txt", $"b{i}\n");

            var message = await Refused(SwapFolder, reverted ? RestoreFolder : null);

            // Git bağın içindeki yolu kendisi reddederse (sembolik bağ) son çağrı `add`'dir ve bağ yerinde kalır.
            var refusedByGit = IsAdd(_calls[^1]);
            if (!refusedByGit)
            {
                Assert.StartsWith(reverted ? ChangedPrefix + "lib/a.txt" : LinkedPrefix + "lib (", message);
            }
            if (!reverted || refusedByGit)
            {
                RestoreFolder();
            }
            AssertCanaryUntouched();
            GitRaw.Run(Repo, "reset", "-q");
        }

        Assert.True(await Commit());
        Assert.Equal(["A\tlib/b.txt", "M\tlib/a.txt"], LastCommit());
        AssertCanaryUntouched();
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task File_replaced_by_a_link_after_the_scan_is_never_committed(bool reverted)
    {
        await InitWithFirstCommit();
        var kind = OperatingSystem.IsWindows() ? "sabit bağ" : "dizin ya da sembolik bağ";
        for (var i = 0; i < Repeats; i++)
        {
            Write("lib/a.txt", $"a{i}\n");
            Write("lib/b.txt", $"b{i}\n");

            var message = await Refused(SwapFile, reverted ? RestoreFile : null);

            Assert.Equal(reverted ? ChangedPrefix + "lib/a.txt" : $"{LinkedPrefix}lib/a.txt ({kind})", message);
            if (!reverted)
            {
                RestoreFile();
            }
            AssertCanaryUntouched();
            GitRaw.Run(Repo, "reset", "-q");
        }

        Assert.True(await Commit());
        Assert.Equal(["A\tlib/b.txt", "M\tlib/a.txt"], LastCommit());
        AssertCanaryUntouched();
    }

    [Fact]
    public async Task Tracked_files_in_an_ignored_folder_are_committed_when_changed_or_deleted()
    {
        await InitWithFirstCommit();
        Write("build/a.txt", "a\n");
        Write("build/b.txt", "b\n");
        RawCommit("build/a.txt", "build/b.txt");
        Write("build/a.txt", "yeni\n");
        File.Delete(InRepo("build/b.txt"));
        Write("build/c.txt", "c\n");

        Assert.True(await Commit());

        Assert.Equal(["D\tbuild/b.txt", "M\tbuild/a.txt"], LastCommit());
        Assert.Equal("yeni\n", GitRaw.Run(Repo, "show", "HEAD:build/a.txt"));
    }

    [Fact]
    public async Task Every_kind_of_change_lands_in_one_commit()
    {
        await InitWithFirstCommit();
        Write("sil.txt", "sil\n");
        Write("klasor/ic.txt", "ic\n");
        Write("dosya", "dosya\n");
        Assert.True(await Commit());

        Write("lib/a.txt", "yeni a\n");
        File.Delete(InRepo("sil.txt"));
        Directory.Delete(InRepo("klasor"), recursive: true);
        Write("klasor", "artık dosya\n");
        File.Delete(InRepo("dosya"));
        Write("dosya/ic.txt", "artık klasör\n");
        Write("çizim dosyası/ığüşö ad.txt", "ad\n");
        List<string> expected =
        [
            "M\tlib/a.txt", "D\tsil.txt", "D\tklasor/ic.txt", "A\tklasor", "D\tdosya", "A\tdosya/ic.txt", "A\tçizim dosyası/ığüşö ad.txt",
        ];
        if (!OperatingSystem.IsWindows())
        {
            foreach (var name in new[] { "lib/x*.txt", "lib/[a].txt", ":(top)y.txt" })
            {
                Write(name, "desen\n");
                expected.Add("A\t" + name);
            }
        }

        Assert.True(await Commit());

        Assert.Equal(Sorted([.. expected]), LastCommit());
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public async Task Long_path_list_is_added_in_several_calls()
    {
        await InitWithFirstCommit();
        var paths = Enumerable.Range(0, 200).Select(i => $"uzun/{i:000}-{new string('x', 50)}").ToArray();

        foreach (var (mode, status) in new[] { ("-A", "A"), ("-u", "M") })
        {
            foreach (var path in paths)
            {
                Write(path, $"içerik {status}\n");
            }

            Assert.True(await Commit());

            var adds = Adds(mode);
            Assert.Equal(2, adds.Length);
            Assert.All(adds, a => Assert.InRange(a.Skip(4).Sum(p => p.Length), 1, GitCliClient.AddPathCharacters));
            Assert.Equal(paths, adds.SelectMany(a => a.Skip(4)));
            Assert.Equal(paths.Select(p => $"{status}\t{p}"), LastCommit());
        }
    }

    [Fact]
    public async Task Failed_add_stops_the_remaining_adds_and_the_commit()
    {
        await InitWithFirstCommit();
        Write("lib/a.txt", "yeni\n");
        Write("lib/b.txt", "b\n");
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) => IsAdd(args) ? Task.FromResult((1, "", "fatal: deneme")) : real(dir, args, ct);

        Assert.Equal("fatal: deneme", await Refused());

        Assert.Single(_calls, a => IsAdd(a));
    }

    [Fact]
    public async Task Converted_line_endings_are_not_reported_as_a_change()
    {
        await InitWithFirstCommit();
        Write(".gitattributes", "*.txt text\n");
        Write("lib/c.txt", "bir\r\niki\r\n");
        Assert.True(await Commit());
        Write("lib/c.txt", "bir\r\niki\r\nüç\r\n");

        Assert.True(await Commit());

        Assert.Equal("bir\niki\nüç\n", GitRaw.Run(Repo, "-c", "core.autocrlf=false", "show", "HEAD:lib/c.txt"));
    }

    [Fact]
    public async Task Add_is_called_only_for_the_list_that_has_paths()
    {
        await InitWithFirstCommit();
        var head = Head();

        Assert.False(await Commit());
        Assert.DoesNotContain(_calls, a => IsAdd(a));
        Assert.Equal(head, Head());

        Write("lib/a.txt", "yeni\n");
        Assert.True(await Commit());
        Assert.Single(Adds("-u"));
        Assert.Empty(Adds("-A"));

        Write("lib/b.txt", "b\n");
        Assert.True(await Commit());
        Assert.Empty(Adds("-u"));
        Assert.Single(Adds("-A"));
    }

    [Fact]
    public async Task File_created_after_the_list_is_left_out_of_the_commit()
    {
        await InitWithFirstCommit();
        File.Delete(InRepo("lib/a.txt"));
        Write("lib/a.txt/ic.txt", "ic\n");
        Write("lib/b.txt", "b\n");

        Assert.True(await Commit(() =>
        {
            Write("lib/sonra.txt", "sonra\n");
            Write("lib/a.txt/sonra.txt", "sonra\n");
        }));

        Assert.Equal(["A\tlib/a.txt/ic.txt", "A\tlib/b.txt", "D\tlib/a.txt"], LastCommit());
        Assert.False(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public async Task New_file_replaced_by_a_folder_after_the_list_is_refused()
    {
        await InitWithFirstCommit();
        Write("lib/b.txt", "b\n");

        var message = await Refused(() =>
        {
            File.Delete(InRepo("lib/b.txt"));
            Write("lib/b.txt/sonra.txt", "sonra\n");
        });

        Assert.Equal(ChangedPrefix + "lib/b.txt/sonra.txt", message);
    }

    /// <summary>Sıra: 1 izlenen değişiklikler, 2 yeni dosyalar, 3 bağ taraması, 4 commit öncesi son denetim. Çıktıdaki `|` NUL yerine geçer.</summary>
    [Theory]
    [InlineData(1, 128, "")]
    [InlineData(1, 0, "lib/a.txt")]
    [InlineData(2, 128, "")]
    [InlineData(2, 0, "../b.txt|")]
    [InlineData(4, 128, "")]
    [InlineData(4, 0, "lib/a.txt")]
    public async Task Unreadable_list_stops_the_commit(int broken, int exit, string output)
    {
        await InitWithFirstCommit();
        Write("lib/a.txt", "yeni\n");
        Write("lib/b.txt", "b\n");
        var seen = 0;
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) => args[0] == "ls-files" && ++seen == broken
            ? Task.FromResult((exit, output.Replace('|', '\0'), ""))
            : real(dir, args, ct);

        await Refused();

        Assert.Equal(broken, seen);
        Assert.Equal(broken == 4, _calls.Any(IsAdd));
    }
}
