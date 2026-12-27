using System.Text;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

[Collection(ChildProcessProbe.CollectionName)]
public sealed class GitCliClientTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly TempDir _tmp = new();
    private readonly GitCliClient _git = new(TestJobs.Shared);

    public void Dispose() => _tmp.Dispose();

    private string Repo => _tmp.Combine("repo");

    private async Task InitWithFirstCommit()
    {
        await _git.InitAsync(Repo, Ct);
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# deneme\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: first", Ct));
    }

    [Fact]
    public async Task Init_creates_repo_on_main_and_it_is_clean()
    {
        await _git.InitAsync(Repo, Ct);

        Assert.True(Directory.Exists(Path.Combine(Repo, ".git")));
        Assert.Equal("main", await _git.CurrentBranchAsync(Repo, Ct));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public async Task Commit_without_changes_returns_false()
    {
        await _git.InitAsync(Repo, Ct);
        Assert.False(await _git.CommitAllAsync(Repo, "chore: empty", Ct));

        File.WriteAllText(Path.Combine(Repo, "README.md"), "# deneme\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: first", Ct));
        Assert.False(await _git.CommitAllAsync(Repo, "chore: nothing", Ct));
        Assert.Equal("1", GitRaw.Run(Repo, "rev-list", "--count", "HEAD").Trim());
    }

    [Fact]
    public async Task Commit_includes_new_modified_and_deleted_files_and_leaves_tree_clean()
    {
        await InitWithFirstCommit();
        File.WriteAllText(Path.Combine(Repo, "yeni.txt"), "yeni\n");
        Directory.CreateDirectory(Path.Combine(Repo, "alt"));
        File.WriteAllText(Path.Combine(Repo, "alt", "derin.txt"), "derin\n");
        Assert.False(await _git.IsCleanAsync(Repo, Ct));

        Assert.True(await _git.CommitAllAsync(Repo, "feat: ekle", Ct));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));

        File.Delete(Path.Combine(Repo, "yeni.txt"));
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# değişti\n");
        Assert.False(await _git.IsCleanAsync(Repo, Ct));
        Assert.True(await _git.CommitAllAsync(Repo, "chore: değiştir", Ct));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
        Assert.Equal("chore: değiştir", GitRaw.Run(Repo, "log", "-1", "--format=%s").Trim());
        Assert.Equal("3", GitRaw.Run(Repo, "rev-list", "--count", "HEAD").Trim());
    }

    [Fact]
    public async Task Branch_commit_diff_checkout_and_no_ff_merge()
    {
        await InitWithFirstCommit();

        await _git.CreateBranchAsync(Repo, "ozellik/abc12345", Ct);
        Assert.Equal("ozellik/abc12345", await _git.CurrentBranchAsync(Repo, Ct));
        File.WriteAllText(Path.Combine(Repo, "özellik.txt"), "çğıöşü\n", new UTF8Encoding(false));
        Assert.True(await _git.CommitAllAsync(Repo, "feat: ilk özellik", Ct));

        var diff = await _git.DiffAsync(Repo, "main", "ozellik/abc12345", null, Ct);
        Assert.Contains("özellik.txt", diff);
        Assert.Contains("+çğıöşü", diff);

        await _git.CheckoutAsync(Repo, "main", Ct);
        Assert.Equal("main", await _git.CurrentBranchAsync(Repo, Ct));
        Assert.False(File.Exists(Path.Combine(Repo, "özellik.txt")));

        await _git.MergeNoFfAsync(Repo, "ozellik/abc12345", "merge: ilk özellik", Ct);

        Assert.True(File.Exists(Path.Combine(Repo, "özellik.txt")));
        Assert.Equal("main", await _git.CurrentBranchAsync(Repo, Ct));
        var parents = GitRaw.Run(Repo, "rev-list", "--parents", "-n", "1", "HEAD").Trim().Split(' ');
        Assert.Equal(3, parents.Length);
        Assert.Equal("merge: ilk özellik", GitRaw.Run(Repo, "log", "-1", "--format=%s").Trim());
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public async Task Create_branch_starts_from_main_even_when_on_another_branch()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/a", Ct);
        File.WriteAllText(Path.Combine(Repo, "a.txt"), "a\n");
        await _git.CommitAllAsync(Repo, "feat: a", Ct);

        await _git.CreateBranchAsync(Repo, "ozellik/b", Ct);

        Assert.Equal("ozellik/b", await _git.CurrentBranchAsync(Repo, Ct));
        Assert.False(File.Exists(Path.Combine(Repo, "a.txt")));
    }

    [Fact]
    public async Task Checkout_of_missing_branch_throws_git_exception_with_stderr()
    {
        await InitWithFirstCommit();

        var ex = await Assert.ThrowsAsync<GitException>(() => _git.CheckoutAsync(Repo, "olmayan-dal", Ct));

        Assert.Contains("olmayan-dal", ex.Message);
        Assert.True(ex.Message.Length <= 500);
        Assert.Equal("main", await _git.CurrentBranchAsync(Repo, Ct));
    }

    [Fact]
    public async Task Option_like_ref_names_are_rejected()
    {
        await InitWithFirstCommit();

        await Assert.ThrowsAsync<GitException>(() => _git.CheckoutAsync(Repo, "--orphan", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.CreateBranchAsync(Repo, "-x", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.DiffAsync(Repo, "main", "--output=x", null, Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.MergeNoFfAsync(Repo, "--abort", "m", Ct));
        Assert.False(File.Exists(Path.Combine(Repo, "x")));
    }

    [Fact]
    public async Task Conflicting_merge_throws_and_is_aborted()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/c", Ct);
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# dal\n");
        await _git.CommitAllAsync(Repo, "feat: dal", Ct);
        await _git.CheckoutAsync(Repo, "main", Ct);
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# ana\n");
        await _git.CommitAllAsync(Repo, "feat: ana", Ct);

        await Assert.ThrowsAsync<GitException>(() => _git.MergeNoFfAsync(Repo, "ozellik/c", "merge: c", Ct));

        Assert.False(File.Exists(Path.Combine(Repo, ".git", "MERGE_HEAD")));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
        Assert.Equal("# ana\n", File.ReadAllText(Path.Combine(Repo, "README.md")));
    }

    [Fact]
    public async Task Line_endings_are_stored_as_written_and_tree_stays_clean()
    {
        await _git.InitAsync(Repo, Ct);
        File.WriteAllBytes(Path.Combine(Repo, "crlf.txt"), Encoding.ASCII.GetBytes("a\r\nb\r\n"));
        File.WriteAllBytes(Path.Combine(Repo, "lf.txt"), Encoding.ASCII.GetBytes("a\nb\n"));

        Assert.True(await _git.CommitAllAsync(Repo, "chore: eol", Ct));

        Assert.True(await _git.IsCleanAsync(Repo, Ct));
        Assert.Equal("a\r\nb\r\n", GitRaw.Run(Repo, "-c", "core.autocrlf=false", "show", "HEAD:crlf.txt"));
        Assert.Equal("a\nb\n", GitRaw.Run(Repo, "-c", "core.autocrlf=false", "show", "HEAD:lf.txt"));
    }

    [Fact]
    public async Task Git_child_does_not_see_parent_canary_variable()
    {
        await _git.InitAsync(Repo, Ct);
        var envDump = OperatingSystem.IsWindows() ? "!set; :" : "!env";
        GitRaw.Run(Repo, "config", "alias.envdump", envDump);
        Environment.SetEnvironmentVariable("CANARY_PROC", "CANARY-PROC-5555");
        try
        {
            var output = await _git.RunAsync(Repo, ["envdump"], Ct);

            Assert.DoesNotContain("CANARY-", output);
            Assert.Contains("GIT_TERMINAL_PROMPT=0", output);
        }
        finally
        {
            Environment.SetEnvironmentVariable("CANARY_PROC", null);
        }
    }

    [Fact]
    public async Task Without_machine_identity_commits_as_founder_os()
    {
        var emptyConfig = _tmp.Combine("bos.gitconfig");
        File.WriteAllText(emptyConfig, "");
        var git = new GitCliClient(TestJobs.Shared, new Dictionary<string, string>
        {
            ["GIT_CONFIG_GLOBAL"] = emptyConfig,
            ["GIT_CONFIG_NOSYSTEM"] = "1",
        });
        await git.InitAsync(Repo, Ct);
        File.WriteAllText(Path.Combine(Repo, "a.txt"), "a\n");

        Assert.True(await git.CommitAllAsync(Repo, "chore: a", Ct));

        Assert.Equal("Founder OS <kopru@founder-os.local>", GitRaw.Run(Repo, "log", "-1", "--format=%an <%ae>").Trim());
        Assert.Equal("Founder OS <kopru@founder-os.local>", GitRaw.Run(Repo, "log", "-1", "--format=%cn <%ce>").Trim());
    }

    [Fact]
    public async Task Without_machine_identity_merges_as_founder_os()
    {
        var emptyConfig = _tmp.Combine("bos-merge.gitconfig");
        File.WriteAllText(emptyConfig, "");
        var git = new GitCliClient(TestJobs.Shared, new Dictionary<string, string>
        {
            ["GIT_CONFIG_GLOBAL"] = emptyConfig,
            ["GIT_CONFIG_NOSYSTEM"] = "1",
        });
        await git.InitAsync(Repo, Ct);
        File.WriteAllText(Path.Combine(Repo, "a.txt"), "a\n");
        Assert.True(await git.CommitAllAsync(Repo, "chore: a", Ct));
        await git.CreateBranchAsync(Repo, "ozellik/kimliksiz", Ct);
        File.WriteAllText(Path.Combine(Repo, "b.txt"), "b\n");
        Assert.True(await git.CommitAllAsync(Repo, "feat: b", Ct));
        await git.CheckoutAsync(Repo, "main", Ct);

        await git.MergeNoFfAsync(Repo, "ozellik/kimliksiz", "merge: b", Ct);

        Assert.Equal(2, GitRaw.Run(Repo, "log", "-1", "--format=%P").Trim().Split(' ').Length);
        Assert.Equal("Founder OS <kopru@founder-os.local>", GitRaw.Run(Repo, "log", "-1", "--format=%an <%ae>").Trim());
        Assert.Equal("Founder OS <kopru@founder-os.local>", GitRaw.Run(Repo, "log", "-1", "--format=%cn <%ce>").Trim());
    }

    [Fact]
    public async Task Failed_merge_abort_does_not_replace_original_exception()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/c2", Ct);
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# dal\n");
        await _git.CommitAllAsync(Repo, "feat: dal", Ct);
        await _git.CheckoutAsync(Repo, "main", Ct);
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# ana\n");
        await _git.CommitAllAsync(Repo, "feat: ana", Ct);
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) => args.Contains("--abort")
            ? Task.FromResult((1, "", "ABORT-FAILED"))
            : real(dir, args, ct);

        var ex = await Assert.ThrowsAsync<GitException>(() => _git.MergeNoFfAsync(Repo, "ozellik/c2", "merge: c2", Ct));

        Assert.DoesNotContain("ABORT-FAILED", ex.Message);
    }

    [Fact]
    public async Task With_machine_identity_still_commits_and_merges_as_founder_os()
    {
        var config = _tmp.Combine("kisi.gitconfig");
        File.WriteAllText(config, "[user]\n\tname = Deneme Kişi\n\temail = deneme@example.test\n", new UTF8Encoding(false));
        var git = new GitCliClient(TestJobs.Shared, new Dictionary<string, string>
        {
            ["GIT_CONFIG_GLOBAL"] = config,
            ["GIT_CONFIG_NOSYSTEM"] = "1",
        });
        await git.InitAsync(Repo, Ct);
        // Test deposunda da başka bir kimlik (yerel ayar, genelden önce gelir).
        GitRaw.Run(Repo, "config", "user.name", "Yerel Kişi");
        GitRaw.Run(Repo, "config", "user.email", "yerel@example.test");
        File.WriteAllText(Path.Combine(Repo, "a.txt"), "a\n");

        Assert.True(await git.CommitAllAsync(Repo, "chore: a", Ct));
        await git.CreateBranchAsync(Repo, "ozellik/deneme", Ct);
        File.WriteAllText(Path.Combine(Repo, "b.txt"), "b\n");
        Assert.True(await git.CommitAllAsync(Repo, "feat: b", Ct));
        await git.CheckoutAsync(Repo, "main", Ct);
        await git.MergeNoFfAsync(Repo, "ozellik/deneme", "merge: b", Ct);

        // Makinenin kimliği tanımlı; köprünün commit'leri yine de köprünün kimliğiyle.
        Assert.Equal("Yerel Kişi", GitRaw.Run(Repo, "config", "user.name").Trim());
        Assert.Equal(
            ["Founder OS <kopru@founder-os.local> chore: a", "Founder OS <kopru@founder-os.local> feat: b", "Founder OS <kopru@founder-os.local> merge: b"],
            GitRaw.Run(Repo, "log", "--format=%an <%ae> %s", "main").Trim().Split('\n').Order(StringComparer.Ordinal));
        Assert.Equal("Founder OS <kopru@founder-os.local>", GitRaw.Run(Repo, "log", "-1", "--format=%cn <%ce>").Trim());
    }

    [Fact]
    public async Task Repository_hooks_do_not_run_for_bridge_operations()
    {
        await _git.InitAsync(Repo, Ct);
        var canary = _tmp.Combine("HOOK-RAN");
        var script = $"#!/bin/sh\necho ran >> '{canary.Replace('\\', '/')}'\n";
        foreach (var hook in new[] { "post-checkout", "post-commit", "post-merge" })
        {
            var hookPath = Path.Combine(Repo, ".git", "hooks", hook);
            File.WriteAllText(hookPath, script, new UTF8Encoding(false));
            if (!OperatingSystem.IsWindows())
            {
                File.SetUnixFileMode(hookPath, File.GetUnixFileMode(hookPath) | UnixFileMode.UserExecute);
            }
        }
        File.WriteAllText(Path.Combine(Repo, "README.md"), "# deneme\n");

        Assert.True(await _git.CommitAllAsync(Repo, "chore: first", Ct));
        await _git.CreateBranchAsync(Repo, "ozellik/kanca", Ct);
        File.WriteAllText(Path.Combine(Repo, "b.txt"), "b\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: b", Ct));
        await _git.CheckoutAsync(Repo, "main", Ct);
        await _git.MergeNoFfAsync(Repo, "ozellik/kanca", "merge: b", Ct);

        Assert.False(File.Exists(canary), "Köprünün git işlemleri depo hook'larını çalıştırmamalı.");
        // Denetim: hook'lar gerçekten çalışır durumda (köprü dışı git ile).
        GitRaw.Run(Repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "commit", "-q", "--allow-empty", "-m", "ctrl");
        Assert.True(File.Exists(canary), "Denetim: hook'lar köprü dışında çalışmalı.");
    }

    [Fact]
    public async Task Hooks_path_and_credential_helper_are_fixed()
    {
        await _git.InitAsync(Repo, Ct);

        Assert.Equal(OperatingSystem.IsWindows() ? "NUL" : "/dev/null", (await _git.RunAsync(Repo, ["config", "--get", "core.hooksPath"], Ct)).Trim());
        Assert.Equal("", (await _git.RunAsync(Repo, ["config", "--get", "credential.helper"], Ct)).Trim());
    }

    /// <summary>Kanarya dosyasına bir satır ekleyen kabuk betiği yazar; (betiğin git'e verilecek yolu, kanarya yolu) döner.</summary>
    private (string Script, string Canary) CanaryScript(string name, string tail)
    {
        var canary = _tmp.Combine($"CANARY-{name}");
        var script = _tmp.Combine($"{name}.sh");
        File.WriteAllText(script, $"#!/bin/sh\necho ran >> '{canary.Replace('\\', '/')}'\n{tail}\n", new UTF8Encoding(false));
        return (script.Replace('\\', '/'), canary);
    }

    [Fact]
    public async Task Repo_fsmonitor_hook_does_not_run_for_bridge_operations()
    {
        await InitWithFirstCommit();
        var (script, canary) = CanaryScript("fsmonitor", "exit 1");
        if (!OperatingSystem.IsWindows())
        {
            File.SetUnixFileMode(script, File.GetUnixFileMode(script) | UnixFileMode.UserExecute);
        }
        GitRaw.Run(Repo, "config", "core.fsmonitor", script);
        Write("a.txt", "a\n");

        Assert.False(await _git.IsCleanAsync(Repo, Ct));
        Assert.True(await _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.False(File.Exists(canary), "Köprünün git işlemleri depo ayarındaki core.fsmonitor betiğini çalıştırmamalı.");
        // Denetim: betik köprü dışında çalışır.
        GitRaw.Run(Repo, "status", "--porcelain");
        Assert.True(File.Exists(canary), "Denetim: core.fsmonitor betiği köprü dışında çalışmalı.");
    }

    [Fact]
    public async Task Fsmonitor_and_background_maintenance_are_fixed_off()
    {
        await _git.InitAsync(Repo, Ct);
        GitRaw.Run(Repo, "config", "core.fsmonitor", "true");
        GitRaw.Run(Repo, "config", "maintenance.auto", "true");
        GitRaw.Run(Repo, "config", "alias.cfg", "!git config --get core.fsmonitor; git config --get maintenance.auto");

        var output = await _git.RunAsync(Repo, ["cfg"], Ct);

        Assert.Equal(["false", "false"], output.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries));
    }

    [Fact]
    public async Task Repo_textconv_does_not_run_for_bridge_diffs()
    {
        await InitWithFirstCommit();
        var (script, canary) = CanaryScript("textconv", "cat \"$1\"");
        Write(".gitattributes", "*.txt diff=k\n");
        Write("a.txt", "a\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: a", Ct));
        GitRaw.Run(Repo, "config", "diff.k.textconv", "sh " + script);
        await _git.CreateBranchAsync(Repo, "ozellik/tc", Ct);
        Write("a.txt", "b\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: b", Ct));

        var diff = await _git.DiffAsync(Repo, "main", "ozellik/tc", null, Ct);

        Assert.Contains("a.txt", diff);
        Assert.False(File.Exists(canary), "Köprünün farkı depo ayarındaki textconv betiğini çalıştırmamalı.");
        // Denetim: betik köprü dışında çalışır.
        GitRaw.Run(Repo, "diff", "main...ozellik/tc");
        Assert.True(File.Exists(canary), "Denetim: textconv betiği köprü dışında çalışmalı.");
    }

    /// <summary>
    /// Belgelenen sınır: depo ayarındaki süzgeç (`filter.*.clean`) köprünün commit'inde hâlâ çalışır. Ajan aynı kullanıcıyla
    /// `.git/config` yazabildiği sürece bu yol açıktır; gitdir ayrımı (F0-2b) gelince bu test ters çevrilir.
    /// </summary>
    [Fact]
    public async Task Repo_filter_driver_still_runs_documented_limit()
    {
        await InitWithFirstCommit();
        var (script, canary) = CanaryScript("filter", "cat");
        Write(".gitattributes", "*.txt filter=k\n");
        GitRaw.Run(Repo, "config", "filter.k.clean", "sh " + script);
        Write("a.txt", "a\n");

        Assert.True(await _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.True(File.Exists(canary), "Sınır değişti: süzgeç artık çalışmıyorsa bu test ve sınıf yorumu güncellenir.");
    }

    [Fact]
    public async Task Uncontained_client_without_job_starts_nothing_and_throws()
    {
        Assert.False(ChildProcessJob.IsContained);
        var git = new GitCliClient();

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() => git.InitAsync(Repo, Ct));

        Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
        Assert.False(Directory.Exists(Path.Combine(Repo, ".git")));
    }

    [Fact]
    public async Task Job_add_failure_throws_containment_exception()
    {
        Directory.CreateDirectory(Repo);
        var job = new ThrowingJob();
        var git = new GitCliClient(job);

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() => git.CurrentBranchAsync(Repo, Ct));

        Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
        Assert.Equal(1, job.Calls);
    }

    private void Write(string relative, string text)
    {
        var path = Path.Combine(Repo, relative.Replace('/', Path.DirectorySeparatorChar));
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        File.WriteAllText(path, text);
    }

    [Fact]
    public async Task Diff_and_changed_files_exclude_the_output_folder_and_never_contain_the_previous_patch()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/01-abc", Ct);
        Write("cikti/x.md", "belge\n");
        Write("lib/a.dart", "void a() {}\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: a", Ct));

        var diff = await _git.DiffAsync(Repo, "main", "ozellik/01-abc", "cikti", Ct);
        var changed = await _git.ChangedFilesAsync(Repo, "main", "ozellik/01-abc", "cikti", Ct);

        Assert.Contains("lib/a.dart", diff);
        Assert.DoesNotContain("cikti/x.md", diff);
        Assert.Equal(["lib/a.dart"], changed);
        Assert.Equal(["cikti/x.md", "lib/a.dart"], await _git.ChangedFilesAsync(Repo, "main", "ozellik/01-abc", null, Ct));

        // İkinci tur: önceki yama commit'li; yeni fark onu içermez.
        Write("cikti/ozellikler/01-a/degisiklik.patch", diff);
        Assert.True(await _git.CommitAllAsync(Repo, "docs: degisiklik", Ct));
        Write("lib/b.dart", "void b() {}\n");
        Assert.True(await _git.CommitAllAsync(Repo, "fix: b", Ct));

        var second = await _git.DiffAsync(Repo, "main", "ozellik/01-abc", "cikti", Ct);

        Assert.Contains("lib/b.dart", second);
        Assert.DoesNotContain("degisiklik.patch", second);
        Assert.DoesNotContain("diff --git a/cikti", second);
        Assert.Equal(["lib/a.dart", "lib/b.dart"], await _git.ChangedFilesAsync(Repo, "main", "ozellik/01-abc", "cikti", Ct));
    }

    [Fact]
    public async Task Option_like_exclude_path_is_rejected()
    {
        await InitWithFirstCommit();

        await Assert.ThrowsAsync<GitException>(() => _git.DiffAsync(Repo, "main", "main", "--output=x", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.ChangedFilesAsync(Repo, "main", "main", "-x", Ct));
    }

    private string Exclude => Path.Combine(Repo, ".git", "info", "exclude");

    /// <summary>Kapıyı atlayarak (köprü dışı git, `add -f`) commit eder.</summary>
    private void RawCommit(string message, params string[] paths)
    {
        GitRaw.Run(Repo, ["add", "-f", "-A", "--", .. paths]);
        GitRaw.Run(Repo, "-c", "user.name=t", "-c", "user.email=t@example.test", "-c", "core.hooksPath=NUL", "commit", "-q", "-m", message);
    }

    private string Staged() => GitRaw.Run(Repo, "diff", "--cached", "--name-only");

    private string Head() => GitRaw.Run(Repo, "rev-parse", "HEAD").Trim();

    private void RemoveExcludeBlock() => File.WriteAllText(Exclude, "");

    [Fact]
    public async Task Local_excludes_block_is_written_once_keeps_other_lines_and_ignores_secrets()
    {
        await InitWithFirstCommit();
        File.WriteAllText(Exclude, "ozel.txt\n");

        await _git.EnsureLocalExcludesAsync(Repo, Ct);
        await _git.EnsureLocalExcludesAsync(Repo, Ct);

        var text = File.ReadAllText(Exclude);
        Assert.Single(text.Split('\n'), l => l == ProtectedPaths.BlockBegin);
        Assert.Single(text.Split('\n'), l => l == ProtectedPaths.BlockEnd);
        Assert.StartsWith("ozel.txt\n", text);
        Assert.Contains(string.Join("\n", [ProtectedPaths.BlockBegin, .. ProtectedPaths.ExcludePatterns, ProtectedPaths.BlockEnd]) + "\n", text);
        Assert.DoesNotContain("\r", text);
        var bytes = File.ReadAllBytes(Exclude);
        Assert.False(bytes is [0xEF, 0xBB, 0xBF, ..]);

        Write(".env.local", "CANARY-env\n");
        Write("android/key.properties", "CANARY-key\n");
        Write("a/b/x.jks", "CANARY-jks\n");
        Write("c/id.key", "CANARY-key\n");
        Write("ozel.txt", "x\n");

        Assert.True(await _git.IsCleanAsync(Repo, Ct));
        Assert.False(await _git.CommitAllAsync(Repo, "chore: sir", Ct));
    }

    [Fact]
    public async Task Local_excludes_replace_an_existing_block_in_place()
    {
        await InitWithFirstCommit();
        File.WriteAllText(Exclude, $"once\n{ProtectedPaths.BlockBegin}\neski\n{ProtectedPaths.BlockEnd}\nsonra\n");

        await _git.EnsureLocalExcludesAsync(Repo, Ct);

        var lines = File.ReadAllText(Exclude).Split('\n');
        Assert.Equal("once", lines[0]);
        Assert.Equal(ProtectedPaths.BlockBegin, lines[1]);
        Assert.DoesNotContain("eski", lines);
        Assert.Equal(["sonra", ""], lines[^2..]);
    }

    [Fact]
    public async Task Local_excludes_refuse_a_gitdir_file_and_write_nothing()
    {
        var real = _tmp.Combine("gercek");
        await _git.InitAsync(real, Ct);
        var realExclude = Path.Combine(real, ".git", "info", "exclude");
        var before = File.Exists(realExclude) ? File.ReadAllText(realExclude) : null;
        Directory.CreateDirectory(Repo);
        File.WriteAllText(Path.Combine(Repo, ".git"), "gitdir: " + Path.Combine(real, ".git").Replace('\\', '/') + "\n");

        await Assert.ThrowsAsync<GitException>(() => _git.EnsureLocalExcludesAsync(Repo, Ct));

        Assert.Equal([".git"], Directory.EnumerateFileSystemEntries(Repo).Select(Path.GetFileName));
        Assert.Equal(before, File.Exists(realExclude) ? File.ReadAllText(realExclude) : null);
    }

    [Fact]
    public async Task Staged_secret_blocks_the_commit_and_leaves_index_and_tree_as_they_are()
    {
        await InitWithFirstCommit();
        await _git.EnsureLocalExcludesAsync(Repo, Ct);
        Write(".env.production", "CANARY-prod\n");
        Write("lib/a.dart", "void a() {}\n");
        RemoveExcludeBlock();
        var head = Head();

        var ex = await Assert.ThrowsAsync<ProtectedPathStagedException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.Contains(".env.production", ex.Message);
        Assert.Equal([".env.production"], ex.Paths);
        Assert.Equal(head, Head());
        Assert.True(File.Exists(Path.Combine(Repo, ".env.production")));
        Assert.True(File.Exists(Path.Combine(Repo, "lib", "a.dart")));
        Assert.Equal([".env.production", "lib/a.dart"], Staged().Split('\n', StringSplitOptions.RemoveEmptyEntries));
    }

    [Fact]
    public async Task Modified_tracked_secret_blocks_the_commit()
    {
        await InitWithFirstCommit();
        Write("config/.env", "CANARY-1\n");
        RawCommit("chore: elle sir", "config/.env");
        await _git.EnsureLocalExcludesAsync(Repo, Ct);
        Write("config/.env", "CANARY-2\n");
        var head = Head();

        var ex = await Assert.ThrowsAsync<ProtectedPathStagedException>(() => _git.CommitAllAsync(Repo, "chore: x", Ct));

        Assert.Contains("config/.env", ex.Message);
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Deleting_a_tracked_secret_is_allowed()
    {
        await InitWithFirstCommit();
        Write("config/.env", "CANARY-1\n");
        Write("lib/a.dart", "void a() {}\n");
        RawCommit("chore: elle sir", "config/.env", "lib/a.dart");
        await _git.EnsureLocalExcludesAsync(Repo, Ct);
        File.Delete(Path.Combine(Repo, "config", ".env"));
        Write("lib/a.dart", "void b() {}\n");

        Assert.True(await _git.CommitAllAsync(Repo, "chore: sir cikar", Ct));

        Assert.Equal("", GitRaw.Run(Repo, "ls-files", "config/.env"));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    /// <summary>
    /// `git mv` index'i doldurur ve önkoşul (h) onu reddeder; aynı ağaç durumu diskte taşımayla kurulur. `add -A` sonrası
    /// rename algılansaydı tek bir `R` satırı olurdu; `--no-renames` hedef yolu `A` olarak gösterir.
    /// </summary>
    [Fact]
    public async Task Renaming_a_tracked_file_to_a_secret_name_is_blocked()
    {
        await _git.InitAsync(Repo, Ct);
        Write("lib/a.dart", "void a() {}\n// yeterince uzun bir içerik, rename benzerliği için\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: a", Ct));
        var head = Head();
        File.Move(Path.Combine(Repo, "lib", "a.dart"), Path.Combine(Repo, ".env.local"));

        var ex = await Assert.ThrowsAsync<ProtectedPathStagedException>(() => _git.CommitAllAsync(Repo, "chore: mv", Ct));

        Assert.Equal([".env.local"], ex.Paths);
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Unborn_head_with_only_a_secret_is_blocked()
    {
        await _git.InitAsync(Repo, Ct);
        Write(".env", "CANARY-unborn\n");

        var ex = await Assert.ThrowsAsync<ProtectedPathStagedException>(() => _git.CommitAllAsync(Repo, "chore: ilk", Ct));

        Assert.Equal([".env"], ex.Paths);
        await Assert.ThrowsAsync<GitException>(() => _git.RunAsync(Repo, ["rev-parse", "--verify", "-q", "HEAD"], Ct));
    }

    [Fact]
    public async Task Index_filled_outside_the_bridge_is_refused_and_left_untouched()
    {
        await InitWithFirstCommit();
        Write("lib/a.dart", "void a() {}\n");
        Write("lib/b.dart", "void b() {}\n");
        GitRaw.Run(Repo, "add", "lib/a.dart");
        var staged = Staged();
        var status = GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all");
        var head = Head();

        var ex = await Assert.ThrowsAnyAsync<InvalidOperationException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.IsType<IndexNotOwnedException>(ex);
        Assert.Equal("Index köprü dışında değiştirilmiş; commit atılmadı. Aşamalanmış: lib/a.dart", ex.Message);
        Assert.Equal(staged, Staged());
        Assert.Equal(status, GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all"));
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Index_filled_outside_the_bridge_on_unborn_head_is_refused()
    {
        await _git.InitAsync(Repo, Ct);
        Write("lib/a.dart", "void a() {}\n");
        GitRaw.Run(Repo, "add", "lib/a.dart");

        await Assert.ThrowsAsync<IndexNotOwnedException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.Equal("lib/a.dart\n", Staged());
    }

    [Fact]
    public async Task Index_not_owned_message_marks_a_staged_secret_as_protected()
    {
        await InitWithFirstCommit();
        Write(".env", "CANARY-index\n");
        Write("lib/a.dart", "void a() {}\n");
        GitRaw.Run(Repo, "add", ".env", "lib/a.dart");
        var staged = Staged();
        var status = GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all");
        var head = Head();

        var ex = await Assert.ThrowsAsync<IndexNotOwnedException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.Equal(IndexNotOwnedException.DefaultMessage + " Aşamalanmış: .env (korumalı), lib/a.dart", ex.Message);
        Assert.DoesNotContain("CANARY", ex.Message);
        Assert.Equal(staged, Staged());
        Assert.Equal(status, GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all"));
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Index_not_owned_message_lists_five_paths_and_counts_the_rest()
    {
        await InitWithFirstCommit();
        var paths = Enumerable.Range(1, 6).Select(i => $"lib/f{i}.dart").ToArray();
        foreach (var p in paths)
        {
            Write(p, "void f() {}\n");
        }
        GitRaw.Run(Repo, ["add", .. paths]);
        var staged = Staged();
        var status = GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all");
        var head = Head();

        var ex = await Assert.ThrowsAsync<IndexNotOwnedException>(() => _git.CommitAllAsync(Repo, "feat: f", Ct));

        Assert.Equal(
            IndexNotOwnedException.DefaultMessage + " Aşamalanmış: lib/f1.dart, lib/f2.dart, lib/f3.dart, lib/f4.dart, lib/f5.dart ve 1 dosya daha",
            ex.Message);
        Assert.Equal(paths, ex.StagedPaths);
        Assert.Equal(staged, Staged());
        Assert.Equal(status, GitRaw.Run(Repo, "status", "--porcelain", "--untracked-files=all"));
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Index_not_owned_falls_back_to_the_default_message_when_the_staged_list_is_unreadable()
    {
        await InitWithFirstCommit();
        Write("lib/a.dart", "void a() {}\n");
        GitRaw.Run(Repo, "add", "lib/a.dart");
        var calls = new List<string[]>();
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) =>
        {
            calls.Add(args);
            return args is ["diff", "--cached", "--name-status", ..]
                ? Task.FromResult((128, "", "fatal: CANARY-bozuk"))
                : real(dir, args, ct);
        };
        var staged = Staged();
        var head = Head();

        var ex = await Assert.ThrowsAsync<IndexNotOwnedException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.Equal(IndexNotOwnedException.DefaultMessage, ex.Message);
        Assert.Empty(ex.StagedPaths);
        Assert.DoesNotContain(calls, a => a.Contains("commit") || a.Contains("add"));
        Assert.Equal(staged, Staged());
        Assert.Equal(head, Head());
    }

    [Theory]
    [InlineData("exit128")]
    [InlineData("odd")]
    [InlineData("unknown")]
    public async Task Unreadable_staged_list_fails_closed_without_commit(string mode)
    {
        await InitWithFirstCommit();
        Write("lib/a.dart", "void a() {}\n");
        var calls = new List<string[]>();
        var real = _git.Exec;
        _git.Exec = (dir, args, ct) =>
        {
            calls.Add(args);
            if (args is ["diff", "--cached", "--name-status", ..])
            {
                return Task.FromResult(mode switch
                {
                    "exit128" => (128, "", "fatal: CANARY-bozuk"),
                    "odd" => (0, "M\0lib/a.dart\0A\0", ""),
                    _ => (0, "Q\0lib/a.dart\0", ""),
                });
            }
            return real(dir, args, ct);
        };
        var head = Head();

        await Assert.ThrowsAsync<GitException>(() => _git.CommitAllAsync(Repo, "feat: a", Ct));

        Assert.Contains(calls, a => a is ["diff", "--cached", "--name-status", ..]);
        Assert.DoesNotContain(calls, a => a.Contains("commit"));
        Assert.Equal(head, Head());
    }

    [Fact]
    public async Task Merge_with_a_secret_at_the_branch_tip_is_aborted()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/sir", Ct);
        Write("secrets/.env.production", "CANARY-dal\n");
        RawCommit("chore: elle sir", "secrets/.env.production");
        var source = Head();
        await _git.CheckoutAsync(Repo, "main", Ct);
        var target = Head();

        var ex = await Assert.ThrowsAsync<ProtectedPathStagedException>(() => _git.MergeNoFfAsync(Repo, "ozellik/sir", "merge: sir", Ct));

        Assert.Contains("secrets/.env.production", ex.Message);
        Assert.Contains(source, ex.Message);
        Assert.Contains(target, ex.Message);
        Assert.Equal(target, Head());
        Assert.False(File.Exists(Path.Combine(Repo, ".git", "MERGE_HEAD")));
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    /// <summary>Belgelenen sınır: denetim uç ağaca bakar; ara commit'te eklenip silinen sır geçmişle birlikte `main`'e girer (F0-5).</summary>
    [Fact]
    public async Task Merge_passes_when_a_secret_was_added_and_removed_on_the_branch_documented_limit()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/gecmis", Ct);
        Write("secrets/.env", "CANARY-gecmis\n");
        RawCommit("chore: elle sir", "secrets/.env");
        File.Delete(Path.Combine(Repo, "secrets", ".env"));
        Write("lib/a.dart", "void a() {}\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: sir cikar", Ct));
        await _git.CheckoutAsync(Repo, "main", Ct);

        await _git.MergeNoFfAsync(Repo, "ozellik/gecmis", "merge: gecmis", Ct);

        Assert.Equal("", GitRaw.Run(Repo, "ls-tree", "-r", "--name-only", "main", "secrets"));
        Assert.Contains("chore: elle sir", GitRaw.Run(Repo, "log", "--full-history", "--format=%s", "main", "--", "secrets/.env"));
    }

    [Fact]
    public async Task Clean_merge_creates_a_two_parent_commit_pinning_both_tips()
    {
        await InitWithFirstCommit();
        await _git.CreateBranchAsync(Repo, "ozellik/temiz", Ct);
        Write("lib/a.dart", "void a() {}\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: a", Ct));
        var source = Head();
        await _git.CheckoutAsync(Repo, "main", Ct);
        var target = Head();

        await _git.MergeNoFfAsync(Repo, "ozellik/temiz", "merge: temiz", Ct);

        var parents = GitRaw.Run(Repo, "rev-list", "--parents", "-n", "1", "HEAD").Trim().Split(' ');
        Assert.Equal([target, source], parents[1..]);
        Assert.Equal("merge: temiz", GitRaw.Run(Repo, "log", "-1", "--format=%s").Trim());
        var body = GitRaw.Run(Repo, "log", "-1", "--format=%b");
        Assert.Contains(source, body);
        Assert.Contains(target, body);
        Assert.True(await _git.IsCleanAsync(Repo, Ct));
    }

    [Fact]
    public void Bridge_source_never_passes_clean_or_reset_to_git_nor_deletes_directories()
    {
        var dir = new DirectoryInfo(AppContext.BaseDirectory);
        while (dir is not null && !File.Exists(Path.Combine(dir.FullName, "FounderOs.Bridge.sln")))
        {
            dir = dir.Parent;
        }
        Assert.NotNull(dir);
        var src = Path.Combine(dir.FullName, "src");
        var files = Directory.EnumerateFiles(src, "*.cs", SearchOption.AllDirectories)
            .Where(f => !f.Split(Path.DirectorySeparatorChar).Any(p => p is "bin" or "obj"))
            .ToList();
        Assert.Contains(files, f => f.EndsWith("GitCliClient.cs", StringComparison.Ordinal));
        foreach (var file in files)
        {
            var text = File.ReadAllText(file);
            Assert.False(text.Contains("\"clean\"", StringComparison.Ordinal), file);
            Assert.False(text.Contains("\"reset\"", StringComparison.Ordinal), file);
            Assert.False(text.Contains("Directory.Delete", StringComparison.Ordinal), file);
        }
    }

    [Fact]
    public async Task Read_at_merge_base_returns_main_file_where_the_branch_started()
    {
        await InitWithFirstCommit();
        Assert.Null(await _git.ReadAtMergeBaseAsync(Repo, "main", "main", "pubspec.yaml", Ct));
        Write("pubspec.yaml", "name: ilk\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: pubspec", Ct));
        await _git.CreateBranchAsync(Repo, "ozellik/02-x", Ct);
        Write("pubspec.yaml", "name: dal\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: dal", Ct));
        await _git.CheckoutAsync(Repo, "main", Ct);
        Write("pubspec.yaml", "name: sonra\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: sonra", Ct));

        Assert.Equal("name: ilk\n", await _git.ReadAtMergeBaseAsync(Repo, "main", "ozellik/02-x", "pubspec.yaml", Ct));
        Assert.Null(await _git.ReadAtMergeBaseAsync(Repo, "main", "ozellik/02-x", "yok.yaml", Ct));
    }

    [Fact]
    public async Task Missing_folder_or_non_repository_is_a_git_exception()
    {
        await Assert.ThrowsAsync<GitException>(() => _git.CurrentBranchAsync(_tmp.Combine("yok"), Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.IsCleanAsync(_tmp.Combine("yok"), Ct));
    }

    private const string TestBranch = "ozellik/03-t";

    /// <summary>
    /// `main`'de üç test dosyası; dalda biri değişir, biri silinir, biri yeniden adlandırılır (içerik aynı) ve boşluklu, ASCII dışı
    /// adlı yeni bir dosya eklenir. Dal ayrıldıktan sonra `main`'e giren dosya dalın farkına girmez.
    /// </summary>
    private async Task BranchWithTestChanges()
    {
        await InitWithFirstCommit();
        Write("test/a_test.dart", "a\n");
        Write("test/silinen_test.dart", "s\n");
        Write("test/eski_test.dart", "test('e', () {});\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: testler", Ct));
        await _git.CreateBranchAsync(Repo, TestBranch, Ct);
        Write("test/a_test.dart", "a2\n");
        File.Delete(Path.Combine(Repo, "test", "silinen_test.dart"));
        File.Move(Path.Combine(Repo, "test", "eski_test.dart"), Path.Combine(Repo, "test", "yeni_test.dart"));
        Write("test/boşluklu ğ yol_test.dart", "b\n");
        Assert.True(await _git.CommitAllAsync(Repo, "feat: dal", Ct));
        await _git.CheckoutAsync(Repo, "main", Ct);
        Write("main.txt", "sonra\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: sonra", Ct));
    }

    [Fact]
    public async Task Changed_paths_carry_status_and_a_rename_is_a_delete_plus_an_add()
    {
        await BranchWithTestChanges();

        var changed = await _git.ChangedPathsAsync(Repo, "main", TestBranch, Ct);

        Assert.Equal(
            [
                new ChangedPath('M', "test/a_test.dart"),
                new ChangedPath('A', "test/boşluklu ğ yol_test.dart"),
                new ChangedPath('D', "test/eski_test.dart"),
                new ChangedPath('D', "test/silinen_test.dart"),
                new ChangedPath('A', "test/yeni_test.dart"),
            ],
            changed.OrderBy(c => c.Path, StringComparer.Ordinal));
        Assert.DoesNotContain(changed, c => c.Path == "main.txt");
    }

    [Fact]
    public async Task Changed_paths_on_an_invalid_ref_is_a_git_exception()
    {
        await InitWithFirstCommit();

        await Assert.ThrowsAsync<GitException>(() => _git.ChangedPathsAsync(Repo, "main", "yok-dal", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.ChangedPathsAsync(Repo, "main", "-x", Ct));
    }

    [Fact]
    public async Task Read_file_reads_git_objects_at_the_merge_base_and_the_branch_tip_not_the_working_folder()
    {
        await BranchWithTestChanges();
        var mergeBase = await _git.MergeBaseAsync(Repo, "main", TestBranch, Ct);
        // Çalışma klasörü `main`'de ve kirli: okuma ondan etkilenmez.
        Write("test/a_test.dart", "çalışma klasörü\n");

        Assert.Equal(GitRaw.Run(Repo, "rev-parse", "main~1").Trim(), mergeBase);
        Assert.Equal(FileRead.Of("a\n"), await _git.ReadFileAsync(Repo, mergeBase, "test/a_test.dart", Ct));
        Assert.Equal(FileRead.Of("a2\n"), await _git.ReadFileAsync(Repo, TestBranch, "test/a_test.dart", Ct));
        Assert.Equal(FileRead.Of("test('e', () {});\n"), await _git.ReadFileAsync(Repo, mergeBase, "test/eski_test.dart", Ct));
        Assert.Equal(FileRead.Of("b\n"), await _git.ReadFileAsync(Repo, TestBranch, "test/boşluklu ğ yol_test.dart", Ct));
        Assert.Equal(FileRead.Missing, await _git.ReadFileAsync(Repo, TestBranch, "test/eski_test.dart", Ct));
        Assert.Equal(FileRead.Missing, await _git.ReadFileAsync(Repo, mergeBase, "test/yeni_test.dart", Ct));
        Assert.Equal(FileRead.Missing, await _git.ReadFileAsync(Repo, TestBranch, "test/a_test", Ct));
    }

    [Fact]
    public async Task Read_file_of_a_folder_a_symlink_or_a_submodule_is_unreadable()
    {
        await InitWithFirstCommit();
        var blob = GitRaw.Run(Repo, "rev-parse", "HEAD:README.md").Trim();
        var commit = GitRaw.Run(Repo, "rev-parse", "HEAD").Trim();
        // Dosya sistemine bağ yazmadan index'e bağ (120000) ve alt modül (160000) girdisi eklenir.
        GitRaw.Run(Repo, "update-index", "--add", "--cacheinfo", $"120000,{blob},test/bag_test.dart");
        GitRaw.Run(Repo, "update-index", "--add", "--cacheinfo", $"160000,{commit},test/alt_test.dart");
        Write("test/ic/x_test.dart", "x\n");
        GitRaw.Run(Repo, "add", "test/ic/x_test.dart");
        GitRaw.Run(Repo, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "bag");

        Assert.Equal(FileRead.Unreadable, await _git.ReadFileAsync(Repo, "HEAD", "test/bag_test.dart", Ct));
        Assert.Equal(FileRead.Unreadable, await _git.ReadFileAsync(Repo, "HEAD", "test/alt_test.dart", Ct));
        Assert.Equal(FileRead.Unreadable, await _git.ReadFileAsync(Repo, "HEAD", "test/ic", Ct));
        Assert.Equal(FileRead.Of("x\n"), await _git.ReadFileAsync(Repo, "HEAD", "test/ic/x_test.dart", Ct));
    }

    [Fact]
    public async Task Read_file_on_an_invalid_ref_or_path_is_a_git_exception()
    {
        await InitWithFirstCommit();

        await Assert.ThrowsAsync<GitException>(() => _git.ReadFileAsync(Repo, "yok-dal", "README.md", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.ReadFileAsync(Repo, "-x", "README.md", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.ReadFileAsync(Repo, "HEAD", ":(glob)*", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.ReadFileAsync(Repo, "HEAD", "-x", Ct));
        await Assert.ThrowsAsync<GitException>(() => _git.MergeBaseAsync(Repo, "main", "yok-dal", Ct));
    }

    [Theory]
    [InlineData("M\0test/a_test.dart")]
    [InlineData("M\0test/a_test.dart\0A\0")]
    [InlineData("R100\0test/a_test.dart\0test/b_test.dart\0")]
    [InlineData("X\0test/a_test.dart\0")]
    [InlineData("M\0\0")]
    public async Task Unparsable_changed_path_list_is_a_git_exception_not_an_empty_list(string output)
    {
        using var git = new GitCliClient(TestJobs.Shared);
        git.Exec = (_, _, _) => Task.FromResult((0, output, ""));

        await Assert.ThrowsAsync<GitException>(() => git.ChangedPathsAsync(Repo, "main", "dal", Ct));
    }

    [Fact]
    public async Task Changed_path_keeps_the_path_exactly_as_git_wrote_it()
    {
        using var git = new GitCliClient(TestJobs.Shared);
        git.Exec = (_, _, _) => Task.FromResult((0, "M\0 test/a_test.dart \0", ""));

        Assert.Equal([new ChangedPath('M', " test/a_test.dart ")], await git.ChangedPathsAsync(Repo, "main", "dal", Ct));
    }

    /// <summary>`PrepareEnvironment`'ın izin listesine eklediği adlar.</summary>
    private static readonly string[] GitClientExtras =
        ["GIT_TERMINAL_PROMPT", "GIT_EDITOR", "GIT_SEQUENCE_EDITOR", "GIT_PAGER", "GIT_ASKPASS", "GCM_INTERACTIVE"];

    /// <summary>git'in takma ad sürecine kendisinin eklediği adlar; köprünün ortamından gelmezler.</summary>
    private static readonly string[] AddedByGit =
    [
        "GIT_CONFIG_PARAMETERS", // `-c` seçeneklerini (FixedConfig) alt sürece taşır
        "GIT_EXEC_PATH", // git'in kendi komut klasörü
        "GIT_PREFIX", // takma adın çağrıldığı alt klasör
    ];

    /// <summary>Git for Windows'un başlatıcısının ve uyum katmanının, ebeveynde yoksa kendisinin kurduğu adlar.</summary>
    private static readonly string[] AddedByGitForWindows =
    [
        "MSYSTEM", // başlatıcı: MSYS2 ortamının adı
        "PLINK_PROTOCOL", // başlatıcı: plink için ssh varsayılanı
        "HOME", // HOMEDRIVE ve HOMEPATH'ten ya da USERPROFILE'dan türetilir
        "TMPDIR", // TMP ya da TEMP'ten türetilir
        "TERM", // renk desteği için varsayılan uçbirim adı
        "COLORTERM", // TERM varsayılanıyla birlikte kurulur (yeni Windows sürümlerinde "truecolor")
        "LC_CTYPE", // LANG yoksa UTF-8 varsayılanı
    ];

    [Theory]
    [InlineData("Bridge__Token")]
    [InlineData("bridge__token")]
    public async Task Git_child_sees_exactly_the_allowed_names_and_no_secret(string tokenName)
    {
        await _git.InitAsync(Repo, Ct);
        // Tek sözcüklü takma adı git kabuksuz başlatır: döküme kabuk değişkeni karışmaz (Windows'ta Git'in kendi env'i).
        GitRaw.Run(Repo, "config", "alias.envdump", "!env");

        var output = await ChildProcessProbe.RunWithCanariesAsync(tokenName, () => _git.RunAsync(Repo, ["envdump"], Ct));

        ChildProcessProbe.AssertNames(output, GitClientExtras,
            OperatingSystem.IsWindows() ? AddedByGit.Concat(AddedByGitForWindows) : AddedByGit);
    }
}
