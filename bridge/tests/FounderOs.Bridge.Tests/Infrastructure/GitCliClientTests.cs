using System.Text;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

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
        GitRaw.Run(Repo, "config", "alias.envdump", "!set; :");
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
            File.WriteAllText(Path.Combine(Repo, ".git", "hooks", hook), script, new UTF8Encoding(false));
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

    [Fact]
    public async Task Clean_ignored_removes_ignored_files_only()
    {
        await _git.InitAsync(Repo, Ct);
        Write(".gitignore", "build/\n*.log\n");
        Assert.True(await _git.CommitAllAsync(Repo, "chore: ignore", Ct));
        Write("build/out.txt", "x\n");
        Write("a.log", "x\n");
        Write("yeni.txt", "izlenmiyor\n");

        await _git.CleanIgnoredAsync(Repo, Ct);

        Assert.False(Directory.Exists(Path.Combine(Repo, "build")));
        Assert.False(File.Exists(Path.Combine(Repo, "a.log")));
        Assert.True(File.Exists(Path.Combine(Repo, "yeni.txt")));
        Assert.True(File.Exists(Path.Combine(Repo, ".gitignore")));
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
}
