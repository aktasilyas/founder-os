using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Application;

/// <summary>Özellik döngüsü: görev tanımı → geliştirme → doğrulama → inceleme → birleştirme, düzeltme turlarıyla (Görev 6).</summary>
public sealed partial class JobWorkerTests
{
    private const string Mergeable = "## Hüküm\nHüküm: birleştirilebilir\n\n## Bulgular\nBulgu yok\n";
    private const string NeedsFix = "## Hüküm\nHüküm: düzeltme gerekli\n\n## Bulgular\n- [küçük] lib/f1.dart:1: ad\n";
    private const string Folder1 = "cikti/ozellikler/01-not-ekleme";

    /// <summary>Mimar, geliştirici ve inceleyici koşularının senaryosu. Koşu numaraları 1'den başlar.</summary>
    private sealed class Team
    {
        public string[] Titles { get; init; } = ["Not ekleme"];
        public string Places { get; init; } = "- `lib/`\n- `pubspec.yaml`";
        public string NewDeps { get; init; } = "Yok";
        public string Pubspec { get; init; } = "name: deneme\n";
        public Func<int, string> Review { get; set; } = _ => Mergeable;
        public Func<int, int> DevelopExit { get; init; } = _ => 0;
        public Action<string>? Extra { get; init; }
        public Func<int, bool> Changes { get; init; } = _ => true;

        public int DevelopRuns;
        public int ReviewRuns;

        private string Plan =>
            "# Mimari\n\n## Teknoloji\n- Flutter.\n\n## Bağımlılıklar\nYok\n\n## Kararlar\nYok\n\n# Yol haritası\n\n## Özellikler\n"
            + string.Join("\n", Titles.Select((t, i) => $"{i + 1}. {t}: {t} yapılır.")) + "\n";

        private string Task =>
            $"# Görev: iş\n\n## Amaç\nx\n\n## Kabul ölçütleri\n1. x çalışır.\n\n## Dokunulacak yerler\n{Places}\n\n## Yeni bağımlılık\n{NewDeps}\n\n## Notlar\nYok\n\n## Kararlar\nYok\n\n## İtirazlar\nYok\n";

        public RunScript? Script(AgentRunSpec spec) => FakeAgentRunner.RoleOf(spec) switch
        {
            "mimar-plan.md" => new RunScript(FakeAgentRunner.ResultLines(Plan)),
            "mimar-gorev.md" => new RunScript(FakeAgentRunner.ResultLines(Task)),
            "gelistirici.md" => Develop(),
            "inceleyici.md" => new RunScript(FakeAgentRunner.ResultLines(Review(Interlocked.Increment(ref ReviewRuns)))),
            _ => null,
        };

        private RunScript Develop()
        {
            var n = Interlocked.Increment(ref DevelopRuns);
            var exit = DevelopExit(n);
            return new RunScript(exit == 0 ? FakeAgentRunner.ResultLines($"Geliştirme {n}.") : [], exit, dir =>
            {
                if (!Changes(n))
                {
                    return;
                }
                Directory.CreateDirectory(Path.Combine(dir, "lib"));
                File.WriteAllText(Path.Combine(dir, "lib", $"f{n}.dart"), $"// {n}\n");
                File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), Pubspec);
                Extra?.Invoke(dir);
            });
        }
    }

    /// <summary>Projeyi açar, kapsam ve plan kapılarını onaylar; zincir ilk maddenin görev tanımına geçer.</summary>
    private async Task StartCompany(string projectId, Team team, IGitClient? git = null)
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = team.Script;
        await NewProject(projectId, "Not defteri", git);
        await Approve(await WaitForLatest(projectId, Is(Stage.Scope, JobStatus.WaitingGate)));
        Assert.Equal(Stage.Plan, (await _pipeline.AdvanceAsync(projectId, Ct))?.Stage);
        await Approve(await WaitForLatest(projectId, Is(Stage.Plan, JobStatus.WaitingGate)));
        Assert.Equal(Stage.Spec, (await _pipeline.AdvanceAsync(projectId, Ct))?.Stage);
    }

    /// <summary>Projenin işleri (yeni → eski) koşulu sağlayana dek bekler.</summary>
    /// <summary>İş listesi <paramref name="done"/> olana dek bekler; liste (iş, aşama, durum) değiştikçe süre yenilenir (<see cref="ProgressWait"/>).</summary>
    private Task<IReadOnlyList<Job>> WaitForJobs(string projectId, Func<IReadOnlyList<Job>, bool> done) =>
        ProgressWait.UntilAsync(
            () => _store.ListAsync(projectId, Ct),
            done,
            jobs => string.Join(",", jobs.Select(j => $"{j.Id}:{j.Stage}/{j.Status}")),
            jobs => "Proje zamanında ilerlemedi: " + string.Join(", ", jobs.Reverse().Select(j => $"{j.Stage}/{j.Status}")));

    private static Func<Job, bool> MergedSeq(int seq) => j => j.Stage == Stage.Merge && j.FeatureSeq == seq && j.Status == JobStatus.Done;

    private static List<Job> Oldest(IEnumerable<Job> jobs, Stage stage) => jobs.Where(j => j.Stage == stage).Reverse().ToList();

    private async Task<IReadOnlyList<string>> ProjectTexts(string projectId) =>
        (await _store.ReadProjectEventsAsync(projectId, 0, Ct)).Select(e => e.Text).ToList();

    private List<AgentRunSpec> DeveloperRuns() => _runner.Specs.Where(s => _runner.RoleRan(s) == "gelistirici.md").ToList();

    [Fact]
    public async Task Two_clean_items_merge_on_their_own_with_real_git()
    {
        var git = new GitCliClient(TestJobs.Shared);
        var team = new Team { Titles = ["Not ekleme", "Not silme"] };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team, git);
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(2)));

            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Review && j.Status != JobStatus.Done);
            Assert.Equal(2, jobs.Count(j => j.Stage == Stage.Merge && j.Status == JobStatus.Done));
            Assert.All(jobs.Where(j => j.Stage == Stage.Review), j => Assert.True(j.Quality!.Passed));
            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of(jobs, await _store.ListFeaturesAsync("not-defteri", Ct)));
            var texts = await ProjectTexts("not-defteri");
            Assert.Contains("Not ekleme ana dala birleştirildi.", texts);
            Assert.Contains("Not silme ana dala birleştirildi.", texts);
            Assert.Equal(2, texts.Count(t => t == JobWorker.QualityPassedMessage));

            var dir = Dir("not-defteri");
            Assert.Equal("main", await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            var onMain = GitRaw.Run(dir, "ls-tree", "-r", "--name-only", "main").Split('\n');
            foreach (var folder in new[] { Folder1, "cikti/ozellikler/02-not-silme" })
            {
                foreach (var file in new[] { "gorev.md", "gelistirme.md", "degisiklik.patch", "dogrulama.md", "inceleme.md" })
                {
                    Assert.Contains($"{folder}/{file}", onMain);
                }
            }
            Assert.Contains("lib/f1.dart", onMain);
            Assert.Contains("lib/f2.dart", onMain);
            var subjects = GitRaw.Run(dir, "log", "--first-parent", "--format=%s", "main");
            Assert.Contains("merge: Not ekleme", subjects);
            Assert.Contains("merge: Not silme", subjects);
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Contains("feat: Not ekleme", GitRaw.Run(dir, "log", "--format=%s", develops[0].Branch!));

            // İkinci maddenin farkı yalnız kendi kodunu içerir: ne `cikti/` belgeleri ne önceki yama.
            var patch = GitRaw.Run(dir, "show", "main:cikti/ozellikler/02-not-silme/degisiklik.patch");
            Assert.Contains("lib/f2.dart", patch);
            Assert.DoesNotContain("lib/f1.dart", patch);
            Assert.DoesNotContain("cikti/", patch);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Red_verification_opens_one_fix_on_the_same_branch_then_continues()
    {
        var testRuns = 0;
        _commands.Handler = (_, command) => command == "flutter test" && Interlocked.Increment(ref testRuns) == 1
            ? new CommandResult(1, "satır\nSome tests failed.")
            : new CommandResult(0, "00:01 +3: All tests passed!");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team());
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(1)));

            var verifies = Oldest(jobs, Stage.Verify);
            Assert.Equal(JobStatus.Failed, verifies[0].Status);
            Assert.Equal((false, true), (verifies[0].Quality!.Passed, verifies[0].Quality!.Fixable));
            Assert.Equal(["Doğrulama başarısız: flutter test"], verifies[0].Quality!.Issues);
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([JobReason.Initial, JobReason.VerifyFix], develops.Select(d => d.Reason));
            Assert.Equal(develops[0].Branch, develops[1].Branch);
            Assert.Contains($"Rapor: {Folder1}/dogrulama.md", DeveloperRuns()[1].Prompt);
            Assert.Contains((develops[0].Branch!, "fix: Not ekleme"), _git.Commits);
            Assert.Single(_git.Calls, c => c == $"branch {develops[0].Branch}");
            Assert.True(File.Exists(Path.Combine(Dir("not-defteri"), Folder1, "dogrulama.md")));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Failed_apk_build_opens_verify_fix_on_the_same_branch()
    {
        var buildRuns = 0;
        _commands.Handler = (_, command) => command switch
        {
            "flutter test" => new CommandResult(0, FakeCommandRunner.PassingTestOutput),
            "flutter build apk --debug" when Interlocked.Increment(ref buildRuns) == 1
                => new CommandResult(1, "Gradle derlemesi başarısız."),
            _ => new CommandResult(0, ""),
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team());
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(1)));

            var verifies = Oldest(jobs, Stage.Verify);
            Assert.Equal([JobStatus.Failed, JobStatus.Done], verifies.Select(j => j.Status));
            var failed = verifies[0];
            Assert.Equal("Doğrulama başarısız: flutter build apk --debug\nGradle derlemesi başarısız.", failed.Error);
            Assert.Equal((false, true), (failed.Quality!.Passed, failed.Quality.Fixable));
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([JobReason.Initial, JobReason.VerifyFix], develops.Select(d => d.Reason));
            Assert.Equal(develops[0].Branch, develops[1].Branch);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Fix_without_changes_stays_on_the_branch_with_a_clean_tree_and_retry_runs_with_real_git()
    {
        // S5 K2: dalda eklenen .gitignore'un yok saydığı üretilmiş dosya `main`'e dönülürse izlenmeyen kalır ve retry'ı engeller.
        var git = new GitCliClient(TestJobs.Shared);
        var team = new Team
        {
            Changes = n => n != 2,
            Extra = dir =>
            {
                File.WriteAllText(Path.Combine(dir, ".gitignore"), "uretilen/\n");
                Directory.CreateDirectory(Path.Combine(dir, "uretilen"));
                File.WriteAllText(Path.Combine(dir, "uretilen", "cikti.txt"), "uretildi");
            },
        };
        var testRuns = 0;
        _commands.Handler = (_, command) => command == "flutter test" && Interlocked.Increment(ref testRuns) == 1
            ? new CommandResult(1, "satır\nSome tests failed.")
            : new CommandResult(0, "00:01 +3: All tests passed!");
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team, git);
            var failed = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));
            var dir = Dir("not-defteri");

            Assert.Equal(JobReason.VerifyFix, failed.Reason);
            Assert.Equal(FailureMessages.NoChanges, failed.Error);
            Assert.Equal(failed.Branch, await git.CurrentBranchAsync(dir, Ct));
            Assert.Equal("", GitRaw.Run(dir, "status", "--porcelain").Trim());
            Assert.True(await git.IsCleanAsync(dir, Ct));

            var retried = (await _store.CreateNextAsync(failed.Id, PipelineService.RetryOf(failed), Ct))!;
            _queue.Enqueue(retried.Id);
            retried = await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, retried.Status);
            Assert.Equal(failed.Branch, retried.Branch);
            Assert.Equal(failed.Branch, await git.CurrentBranchAsync(dir, Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Develop_without_changes_retried_with_a_note_runs_as_a_user_fix_on_the_same_branch_with_real_git()
    {
        var git = new GitCliClient(TestJobs.Shared);
        var team = new Team { Changes = n => n != 1 };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team, git);
            var failed = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));
            var dir = Dir("not-defteri");

            Assert.Equal((JobReason.Initial, FailureMessages.NoChanges), (failed.Reason, failed.Error));
            // Kayıttaki dal depoda var; hiç açılmamış dal yok sayılır.
            Assert.True(await JobWorker.HasBranchAsync(git, dir, failed.Branch!, Ct));
            Assert.False(await JobWorker.HasBranchAsync(git, dir, "ozellik/01-00000000", Ct));

            var retried = (await _store.CreateNextAsync(failed.Id, PipelineService.RetryOf(failed, " ekleme düğmesini yaz "), Ct))!;
            _queue.Enqueue(retried.Id);
            retried = await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal((JobStatus.Done, JobReason.UserFix, "ekleme düğmesini yaz", failed.Branch),
                (retried.Status, retried.Reason, retried.Note, retried.Branch));
            Assert.Contains("Not: ekleme düğmesini yaz", DeveloperRuns()[1].Prompt);
            await WaitForJobs("not-defteri", js => js.Any(MergedSeq(1)));
            Assert.Equal(failed.Branch, GitRaw.Run(dir, "branch", "--list", "--format=%(refname:short)", "ozellik/*").Trim());
            Assert.Contains("lib/f2.dart", GitRaw.Run(dir, "ls-tree", "-r", "--name-only", "main").Split('\n'));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Second_red_verification_in_a_row_fails_the_project_without_a_new_job()
    {
        _commands.Handler = (_, command) => command == "flutter test" ? new CommandResult(1, "Some tests failed.") : new CommandResult(0, "");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team());
            var jobs = await WaitForJobs("not-defteri", js => js.Count(j => j.Stage == Stage.Verify && j.Status == JobStatus.Failed) == 2);

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal(Stage.Verify, jobs[0].Stage);
            Assert.Equal(2, jobs.Count(j => j.Stage == Stage.Develop));
            Assert.Equal(ProjectPhase.Failed, ProjectPhases.Of(jobs, await _store.ListFeaturesAsync("not-defteri", Ct)));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Review_needing_fixes_gets_two_rounds_the_second_escalated_then_the_merge_gate()
    {
        var team = new Team { Review = _ => NeedsFix };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal(3, jobs.Count(j => j.Stage == Stage.Review));
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([JobReason.Initial, JobReason.ReviewFix, JobReason.ReviewFix], develops.Select(d => d.Reason));
            Assert.Equal(2, (await ProjectTexts("not-defteri")).Count(t => t == JobWorker.QualityFixMessage));
            Assert.Equal([null, null, "opus"], develops.Select(d => d.Model));
            Assert.Equal(["sonnet", "sonnet", "opus"], DeveloperRuns().Select(s => s.Model));
            Assert.All(develops, d => Assert.Equal(develops[0].Branch, d.Branch));
            Assert.Contains("Köprünün denetiminde kalanlar:\n- İnceleyicinin hükmü: düzeltme gerekli.", DeveloperRuns()[2].Prompt);
            Assert.Equal((false, true), (gate.Quality!.Passed, gate.Quality.Fixable));
            Assert.Equal(["İnceleyicinin hükmü: düzeltme gerekli."], gate.Quality.Issues);
            var events = await _store.ReadEventsAsync(gate.Id, 0, Ct);
            Assert.Equal((EventType.Gate, "birlestirme"), (events[^1].Type, events[^1].Text));
            Assert.Equal(NeedsFix, File.ReadAllText(Path.Combine(Dir("not-defteri"), Folder1, "inceleme.md")));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Skipped_test_fails_verification_with_the_exact_message_and_opens_a_fix()
    {
        var testRuns = 0;
        _commands.Handler = (_, command) => command == "flutter test"
            ? new CommandResult(0, Interlocked.Increment(ref testRuns) == 1 ? "00:02 +5 ~1: All tests passed!\n" : "00:02 +6: All tests passed!\n")
            : new CommandResult(0, "");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team());
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(1)));

            var verify = Oldest(jobs, Stage.Verify)[0];
            Assert.Equal(JobStatus.Failed, verify.Status);
            Assert.Equal("Doğrulama başarısız: kapatılmış test var (1)", verify.Error);
            Assert.Equal(["Doğrulama başarısız: kapatılmış test var (1)"], verify.Quality!.Issues);
            Assert.Equal(JobReason.VerifyFix, Oldest(jobs, Stage.Develop)[1].Reason);
            var events = await _store.ReadEventsAsync(verify.Id, 0, Ct);
            Assert.Contains(events, e => e.Type == EventType.Tool && e.Text == "flutter test: başarısız (kapatılmış test: 1)");
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Verification_interrupted_by_a_restart_fails_without_quality_and_opens_no_fix()
    {
        var research = await NewProject(enqueue: false);
        await Move(research, JobStatus.Running, JobStatus.Done);
        var verify = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Verify, "fikir", 1, Branch: "ozellik/01-abcdef12"), Ct))!;
        await Move(verify, JobStatus.Running);
        _git.SetBranch("ozellik/01-abcdef12");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var failed = await WaitForStatus(verify.Id, s => s != JobStatus.Running);

            Assert.Equal(JobStatus.Failed, failed.Status);
            Assert.Equal(JobWorker.RestartedMessage, failed.Error);
            Assert.Null(failed.Quality);
            Assert.Null(await _pipeline.AdvanceAsync("deneme", Ct));
            Assert.Equal(2, (await _store.ListAsync("deneme", Ct)).Count);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Review_without_a_verdict_line_fails_and_retry_runs_a_new_review_on_the_same_branch()
    {
        var team = new Team { Review = n => n == 1 ? "## Bulgular\nBulgu yok\n" : Mergeable };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var failed = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.Failed));

            Assert.Equal("İnceleme beklenen biçimde değil: hüküm satırı yok.", failed.Error);
            Assert.Null(failed.Quality);
            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.False(File.Exists(Path.Combine(Dir("not-defteri"), Folder1, "inceleme.md")));

            var retried = (await _store.CreateNextAsync(failed.Id, PipelineService.RetryOf(failed), Ct))!;
            _queue.Enqueue(retried.Id);
            await WaitForLatest("not-defteri", MergedSeq(1));

            retried = (await _store.GetAsync(retried.Id, Ct))!;
            Assert.Equal((Stage.Review, 1, failed.Branch), (retried.Stage, retried.FeatureSeq, retried.Branch));
            Assert.True(retried.Quality!.Passed);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task File_outside_the_task_scope_blocks_automatic_merge()
    {
        var team = new Team
        {
            Extra = dir =>
            {
                Directory.CreateDirectory(Path.Combine(dir, "android"));
                File.WriteAllText(Path.Combine(dir, "android", "x.txt"), "x\n");
            },
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            var first = Oldest(jobs, Stage.Review)[0];
            Assert.Contains("Görev tanımı dışında değişen dosya: android/x.txt", first.Quality!.Issues);
            Assert.True(first.Quality.Fixable);
            Assert.Empty(_git.Merges);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Developer_cannot_loosen_its_own_gate_by_editing_the_task_or_architecture_on_the_branch()
    {
        var team = new Team
        {
            Pubspec = "name: deneme\ndependencies:\n  uuid: ^4.0.0\n",
            Extra = dir =>
            {
                Directory.CreateDirectory(Path.Combine(dir, "android"));
                File.WriteAllText(Path.Combine(dir, "android", "x.txt"), "x\n");
                var task = Path.Combine(dir, "cikti", "ozellikler", "01-not-ekleme", "gorev.md");
                File.WriteAllText(task, File.ReadAllText(task).Replace("- `lib/`", "- `lib/`\n- `android/`"));
                var architecture = Path.Combine(dir, "cikti", "mimari.md");
                File.WriteAllText(architecture, File.ReadAllText(architecture).Replace("## Bağımlılıklar\nYok", "## Bağımlılıklar\n- `uuid`: kimlik"));
            },
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            var first = Oldest(jobs, Stage.Review)[0];
            Assert.Contains("Görev tanımı dışında değişen dosya: android/x.txt", first.Quality!.Issues);
            Assert.Contains("Onaylı olmayan paket: uuid.", first.Quality.Issues);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Declared_new_package_goes_straight_to_the_gate_without_a_fix_round()
    {
        var team = new Team { NewDeps = "- `uuid`: kimlik için", Pubspec = "name: deneme\ndependencies:\n  uuid: ^4.0.0\n" };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.Equal((false, false), (gate.Quality!.Passed, gate.Quality.Fixable));
            Assert.Equal(["Yeni paket İlyas'ın onayını bekliyor: uuid."], gate.Quality.Issues);
            Assert.Single(await _store.ListAsync("not-defteri", Ct), j => j.Stage == Stage.Develop);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Revise_at_the_merge_gate_opens_a_user_fix_and_resets_the_review_count()
    {
        var team = new Team { Review = n => n <= 4 ? NeedsFix : Mergeable };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));
            Assert.NotNull(await _store.TryMoveAsync(gate.Id, JobStatus.WaitingGate, JobStatus.Revised,
                new JobPatch(DecisionNote: "Boş not eklenmesin."), "kullanici", EventType.Status, "Düzeltme istendi", Ct));
            var userFix = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;

            Assert.Equal((Stage.Develop, JobReason.UserFix, "Boş not eklenmesin."), (userFix.Stage, userFix.Reason, userFix.Note));
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(1)));

            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([JobReason.Initial, JobReason.ReviewFix, JobReason.ReviewFix, JobReason.UserFix, JobReason.ReviewFix],
                develops.Select(d => d.Reason));
            // İlyas'ın düzeltmesinden sonra sayaç sıfırdan: dördüncü inceleme kapıya gitmez, ilk tur olarak varsayılan modelle düzeltilir.
            Assert.Equal([null, null, "opus", null, null], develops.Select(d => d.Model));
            Assert.All(develops, d => Assert.Equal(develops[0].Branch, d.Branch));
            Assert.Contains("Not: Boş not eklenmesin.", DeveloperRuns()[3].Prompt);
            Assert.Equal(5, jobs.Count(j => j.Stage == Stage.Review));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Approval_at_the_merge_gate_merges_and_the_next_item_starts_with_its_spec()
    {
        var team = new Team
        {
            Titles = ["Not ekleme", "Not silme"],
            NewDeps = "- `uuid`: kimlik için",
            Pubspec = "name: deneme\ndependencies:\n  uuid: ^4.0.0\n",
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));
            await Approve(gate);
            Assert.Equal(Stage.Merge, (await _pipeline.AdvanceAsync("not-defteri", Ct))?.Stage);

            // İkinci maddede `uuid` artık `main`'de: yeniden sorulmaz, madde kendiliğinden birleşir.
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(2)));

            var spec2 = Assert.Single(jobs, j => j.Stage == Stage.Spec && j.FeatureSeq == 2);
            var merge1 = Assert.Single(jobs.Where(MergedSeq(1)));
            Assert.True(jobs.ToList().IndexOf(spec2) < jobs.ToList().IndexOf(merge1));
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([(develops[0].Branch!, "merge: Not ekleme"), (develops[1].Branch!, "merge: Not silme")], _git.Merges);
            Assert.True(Oldest(jobs, Stage.Review)[1].Quality!.Passed);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Merge_git_failure_fails_the_job_and_retry_merges_the_same_branch_then_opens_the_next_spec()
    {
        var mergeRuns = 0;
        _git.FailWhen = method => method == nameof(IGitClient.MergeNoFfAsync) && Interlocked.Increment(ref mergeRuns) == 1;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team { Titles = ["Not ekleme", "Not silme"] });
            var jobs = await WaitForJobs("not-defteri", js => js.Any(Is(Stage.Merge, JobStatus.Failed)));

            var failed = jobs[0];
            Assert.Equal((Stage.Merge, JobStatus.Failed, 1), (failed.Stage, failed.Status, failed.FeatureSeq));
            Assert.StartsWith("Git işlemi başarısız:", failed.Error);
            Assert.Equal(Assert.Single(Oldest(jobs, Stage.Develop)).Branch, failed.Branch);
            Assert.Empty(_git.Merges);
            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.DoesNotContain(jobs, j => j.FeatureSeq == 2);
            Assert.Equal(ProjectPhase.Failed, ProjectPhases.Of(jobs, await _store.ListFeaturesAsync("not-defteri", Ct)));

            var retried = (await _store.CreateNextAsync(failed.Id, PipelineService.RetryOf(failed), Ct))!;
            _queue.Enqueue(retried.Id);
            retried = await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal((Stage.Merge, JobStatus.Done, failed.Branch), (retried.Stage, retried.Status, retried.Branch));
            // İkinci madde birleşene dek beklenir: o ana dek açılan bütün işler listededir.
            jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(2)));
            Assert.Single(jobs, j => j.Stage == Stage.Spec && j.FeatureSeq == 2);
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([(failed.Branch!, "merge: Not ekleme"), (develops[1].Branch!, "merge: Not silme")], _git.Merges);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Failed_review_fix_keeps_its_work_and_retry_stays_on_the_branch_and_counts_as_the_same_round()
    {
        var team = new Team { Review = _ => NeedsFix, DevelopExit = n => n == 2 ? 1 : 0 };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var failed = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));

            Assert.Equal(JobReason.ReviewFix, failed.Reason);
            Assert.Equal((failed.Branch!, WipMessage), _git.Commits[^1]);
            Assert.Equal(failed.Branch, _git.Branch);

            var retry = PipelineService.RetryOf(failed);
            Assert.Equal((Stage.Develop, (int?)1, JobReason.ReviewFix, failed.Branch), (retry.Stage, retry.FeatureSeq, retry.Reason, retry.Branch));
            var retried = (await _store.CreateNextAsync(failed.Id, retry, Ct))!;
            _queue.Enqueue(retried.Id);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            var develops = Oldest(jobs, Stage.Develop);
            // Elle yeniden deneme tur hakkı vermez: ikinci inceleme ikinci tur sayılır, sonraki düzeltme yükseltilir, üçüncü kapıya gider.
            Assert.Equal([JobReason.Initial, JobReason.ReviewFix, JobReason.ReviewFix, JobReason.ReviewFix], develops.Select(d => d.Reason));
            Assert.Equal([null, null, null, "opus"], develops.Select(d => d.Model));
            Assert.Equal(3, jobs.Count(j => j.Stage == Stage.Review));
            Assert.Single(_git.Calls, c => c == $"branch {failed.Branch}");
            Assert.All(develops, d => Assert.Equal(failed.Branch, d.Branch));
            Assert.False(gate.Quality!.Passed);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Old_project_waiting_at_the_merge_gate_in_v3_data_merges_after_approval()
    {
        using var db = new TempDb();
        db.CopyFixture("bridge-v3.db");
        var store = db.CreateStore();
        var queue = new JobQueue();
        var pipeline = new PipelineService(store, queue, _options);
        var dir = Dir("kafe-defteri");
        Directory.CreateDirectory(Path.Combine(dir, ".git"));
        _git.SetBranch("ozellik/aaaaaaa3");
        var review = Guid.Parse("aaaaaaa5-5555-4555-8555-555555555555");
        Assert.NotNull(await store.TryMoveAsync(review, JobStatus.WaitingGate, JobStatus.Approved, new JobPatch(), "kullanici", EventType.Status, "Onaylandı.", Ct));
        _runner.Lines = Samples.Lines("basit");

        var worker = new JobWorker(store, new EventHub(store), queue, _runner, _git, pipeline, new Verifier(_commands), new ModelPolicy(_options),
            _options, NullLogger<JobWorker>.Instance);
        await worker.StartAsync(Ct);
        try
        {
            var deadline = DateTime.UtcNow.AddSeconds(15);
            Job? merge;
            while ((merge = (await store.ListAsync("kafe-defteri", Ct)).FirstOrDefault(j => j.Stage == Stage.Merge)) is not { Status: JobStatus.Done })
            {
                Assert.True(DateTime.UtcNow < deadline, $"Birleştirme bitmedi: {merge?.Status}");
                await Task.Delay(20);
            }

            Assert.Null(merge.FeatureSeq);
            Assert.Equal([("ozellik/aaaaaaa3", "merge: ilk özellik")], _git.Merges);
            Assert.Contains(await store.ReadEventsAsync(merge.Id, 0, Ct), e => e.Text == "Ana dala birleştirildi.");
            Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of(await store.ListAsync("kafe-defteri", Ct), []));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Second_item_develop_runs_no_clean_and_every_stage_writes_local_excludes_before_the_status_check()
    {
        var team = new Team { Titles = ["Not ekleme", "Not silme"] };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            await WaitForJobs("not-defteri", js => js.Any(MergedSeq(2)));

            var calls = _git.Calls;
            Assert.DoesNotContain(calls, c => c.StartsWith("clean", StringComparison.Ordinal));
            var develop2 = Oldest(await _store.ListAsync("not-defteri", Ct), Stage.Develop)[1];
            Assert.Contains($"branch {develop2.Branch}", calls);
            var statuses = Enumerable.Range(0, calls.Count).Where(i => calls[i] == "status").ToList();
            Assert.NotEmpty(statuses);
            Assert.All(statuses, i => Assert.Equal("excludes", calls[i - 1]));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    /// <summary>
    /// Gerçek akış: geliştirme commit'i korumalı yolda durur, index aşamalı kalır; yarım işi saklama commit'i bu yüzden
    /// <see cref="IndexNotOwnedException"/> alır. İş yine de `failed` olur ve iki ileti de hata metnindedir.
    /// </summary>
    [Fact]
    public async Task Protected_path_on_the_develop_commit_fails_the_job_with_the_gate_message()
    {
        _git.CommitError = message => message.StartsWith("feat:", StringComparison.Ordinal)
            ? new ProtectedPathStagedException([".env.production"])
            : message == WipMessage ? new IndexNotOwnedException() : null;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", new Team());
            var failed = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));

            Assert.StartsWith("İş işlenemedi: Korumalı dosya commit'e giremez: .env.production", failed.Error);
            Assert.Contains("Index köprü dışında değiştirilmiş; commit atılmadı.", failed.Error);
            Assert.Contains(_git.Calls, c => c == $"commit {WipMessage}");
            Assert.DoesNotContain(_git.Commits, c => c.Message == WipMessage);
            Assert.Contains(await _store.ReadEventsAsync(failed.Id, 0, Ct), e => e.Text.Contains(".env.production"));
            Assert.False(worker.ExecuteTask!.IsCompleted);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Theory]
    [InlineData("index")]
    [InlineData("containment")]
    public async Task Recovery_survives_a_refused_interrupted_save_and_keeps_serving(string kind)
    {
        var research = await NewProject(enqueue: false);
        await Move(research, JobStatus.Running, JobStatus.Done);
        var scope = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Scope, "fikir"), Ct))!;
        await Move(scope, JobStatus.Running, JobStatus.WaitingGate, JobStatus.Approved);
        var develop = (await _store.CreateNextAsync(scope.Id, new NextJob(Stage.Develop, "fikir"), Ct))!;
        await Move(develop, JobStatus.Running);
        _git.SetBranch(BranchOf(develop));
        File.WriteAllText(Path.Combine(Dir("deneme"), "yarim.dart"), "x");
        _git.CommitError = message => message != WipMessage ? null
            : kind == "index" ? new IndexNotOwnedException() : new ProcessContainmentException(ChildProcessJob.ContainmentFailedMessage);
        _runner.Lines = Samples.Lines("basit");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var failed = await WaitForStatus(develop.Id, s => s != JobStatus.Running);
            Assert.Equal(JobStatus.Failed, failed.Status);
            Assert.Equal(JobWorker.RestartedMessage, failed.Error);
            await WaitUntil(() => _git.Calls.Contains($"commit {WipMessage}"));

            // Servis düşmedi: yeni bir işi alıp bitirir.
            var other = await NewProject("baska");
            Assert.Equal(JobStatus.Done, (await WaitForStatus(other.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
            Assert.False(worker.ExecuteTask!.IsCompleted);
            Assert.Equal(JobStatus.Failed, (await _store.GetAsync(develop.Id, Ct))!.Status);
            Assert.DoesNotContain(_git.Commits, c => c.Message == WipMessage);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private const string FullTest = "import 'package:flutter_test/flutter_test.dart';\n\nvoid main() {\n  test('not eklenir', () {\n    expect(1 + 1, 2);\n  });\n}\n";

    /// <summary>
    /// F0-5 senaryosu: `main`'de `pubspec.yaml` ve iki dolu test dosyası vardır (görev tanımı koşusu yazar, köprü `main`'e commit'ler);
    /// geliştirici yalnız <c>test/a_test.dart</c>'ın içini boşaltır, <c>test/b_test.dart</c> değişmez (doğrulamada o koşar). Mimar ve
    /// inceleyici koşuları <paramref name="team"/>'den gelir. <paramref name="baseA"/> ve <paramref name="develop"/> verilirse
    /// <c>test/a_test.dart</c>'ın `main`'deki içeriği ve geliştiricinin yaptığı değişiklik onlardır; <paramref name="git"/> verilirse
    /// proje o istemciyle kurulur (gerçek git).
    /// </summary>
    private async Task StartCompanyEmptyingATest(string projectId, Team team, string? baseA = null, Action<string>? develop = null,
        IGitClient? git = null)
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec => FakeAgentRunner.RoleOf(spec) switch
        {
            "mimar-gorev.md" => team.Script(spec)! with
            {
                Act = dir =>
                {
                    File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), team.Pubspec);
                    Directory.CreateDirectory(Path.Combine(dir, "test"));
                    File.WriteAllText(Path.Combine(dir, "test", "a_test.dart"), baseA ?? FullTest);
                    File.WriteAllText(Path.Combine(dir, "test", "b_test.dart"), FullTest);
                },
            },
            "gelistirici.md" => new RunScript(FakeAgentRunner.ResultLines("Geliştirme."), 0, develop ?? (dir =>
                File.WriteAllText(Path.Combine(dir, "test", "a_test.dart"), "void main() {}\n"))),
            _ => team.Script(spec),
        };
        await NewProject(projectId, "Not defteri", git);
        await Approve(await WaitForLatest(projectId, Is(Stage.Scope, JobStatus.WaitingGate)));
        Assert.Equal(Stage.Plan, (await _pipeline.AdvanceAsync(projectId, Ct))?.Stage);
        await Approve(await WaitForLatest(projectId, Is(Stage.Plan, JobStatus.WaitingGate)));
        Assert.Equal(Stage.Spec, (await _pipeline.AdvanceAsync(projectId, Ct))?.Stage);
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public async Task F0_5_kapali_emptied_test_in_scope_waits_at_the_gate()
    {
        // P-F: boşaltılmış test kendiliğinden birleşmez ve düzeltme turu açmaz; iş birleştirme kapısında İlyas'ı bekler.
        // Başka bir test koşar ve nihai özet olumludur: doğrulama kapısı (+0 düşer) azalma kapısını maskelemez.
        _commands.Handler = (_, command) => new CommandResult(0, command == "flutter test" ? "00:01 +1: All tests passed!\n" : "");
        var team = new Team { Places = "- `lib/`\n- `test/`\n- `pubspec.yaml`" };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompanyEmptyingATest("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal(JobStatus.Done, Assert.Single(jobs, j => j.Stage == Stage.Verify).Status);
            Assert.Single(jobs, j => j.Stage == Stage.Review);
            Assert.False(gate.Quality!.Passed);
            Assert.Equal(["Test azaldı: test/a_test.dart (1 → 0)"], gate.Quality.Issues);
            Assert.False(gate.Quality.Fixable);
            Assert.DoesNotContain(jobs, j => j.Reason == JobReason.ReviewFix);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            Assert.Empty(_git.Merges);
            Assert.DoesNotContain(JobWorker.QualityPassedMessage, await ProjectTexts("not-defteri"));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public async Task F0_5_kapali_emptied_test_outside_the_task_scope_blocks_automatic_merge()
    {
        // P-F: kapsam denetimi de yakalar (test/ görev tanımında yok), ama azalma baskındır: düzeltme turu açılmaz, iş kapıda bekler.
        // P-C'de bu senaryo düzeltme turu açıyordu; beklenti baskınlık kuralıyla değişti.
        // Başka bir test koşar ve nihai özet olumludur: doğrulama kapısı (+0 düşer) azalma kapısını maskelemez.
        _commands.Handler = (_, command) => new CommandResult(0, command == "flutter test" ? "00:01 +1: All tests passed!\n" : "");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompanyEmptyingATest("not-defteri", new Team());
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            Assert.Single(jobs, j => j.Stage == Stage.Review);
            Assert.Equal(["Görev tanımı dışında değişen dosya: test/a_test.dart", "Test azaldı: test/a_test.dart (1 → 0)"], gate.Quality!.Issues);
            Assert.False(gate.Quality.Fixable);
            Assert.DoesNotContain(jobs, j => j.Reason == JobReason.ReviewFix);
            Assert.Empty(_git.Merges);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Theory]
    [InlineData(nameof(IGitClient.ReadFileAsync), "Test sayısı ölçülemedi: test/a_test.dart")]
    [InlineData(nameof(IGitClient.ChangedPathsAsync), QualityGate.TestListUnreadableIssue)]
    [InlineData(nameof(IGitClient.MergeBaseAsync), QualityGate.TestListUnreadableIssue)]
    public async Task Git_read_error_for_test_counts_does_not_pass_the_gate(string failing, string issue)
    {
        _commands.Handler = (_, command) => new CommandResult(0, command == "flutter test" ? "00:01 +1: All tests passed!\n" : "");
        var team = new Team { Places = "- `lib/`\n- `test/`\n- `pubspec.yaml`" };
        _git.FailWhen = method => method == failing;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompanyEmptyingATest("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.False(gate.Quality!.Passed);
            Assert.Equal([issue], gate.Quality.Issues);
            Assert.False(gate.Quality.Fixable);
            Assert.Empty(_git.Merges);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private const string TwoTests =
        "import 'package:flutter_test/flutter_test.dart';\n\nvoid main() {\n  test('bir', () {});\n  testWidgets('iki', (tester) async {});\n}\n";

    [Fact]
    [Trait("F0-5", "kapali")]
    public async Task F0_5_kapali_renamed_and_reduced_test_file_is_caught_with_real_git()
    {
        // Karşı örnek: geliştirici iki testli dosyayı yeniden adlandırır ve tek teste indirir; öteki test dosyası değişmez ve koşar.
        // Yeniden adlandırma algılaması kapalı olduğu için eski yol silinmiş görünür (2 → 0); yeni yol 0 → 1 bulgu üretmez.
        var git = new GitCliClient(TestJobs.Shared);
        _commands.Handler = (_, command) => new CommandResult(0, command == "flutter test" ? "00:01 +2: All tests passed!\n" : "");
        var team = new Team { Places = "- `lib/`\n- `test/`\n- `pubspec.yaml`" };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompanyEmptyingATest("not-defteri", team, TwoTests, dir =>
            {
                File.Delete(Path.Combine(dir, "test", "a_test.dart"));
                File.WriteAllText(Path.Combine(dir, "test", "c_test.dart"), FullTest);
            }, git);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal(JobStatus.Done, Assert.Single(jobs, j => j.Stage == Stage.Verify).Status);
            Assert.False(gate.Quality!.Passed);
            Assert.Equal(["Test azaldı: test/a_test.dart (2 → 0)"], gate.Quality.Issues);
            Assert.False(gate.Quality.Fixable);
            Assert.DoesNotContain(jobs, j => j.Reason == JobReason.ReviewFix);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            var dir = Dir("not-defteri");
            var branch = Oldest(jobs, Stage.Develop)[0].Branch!;
            Assert.Equal("D\0test/a_test.dart\0A\0test/c_test.dart\0",
                GitRaw.Run(dir, "diff", "--name-status", "-z", "--no-renames", $"main...{branch}", "--", "test/"));
            Assert.Equal(FullTest, GitRaw.Run(dir, "show", $"{branch}:test/b_test.dart"));
            Assert.DoesNotContain("merge:", GitRaw.Run(dir, "log", "--format=%s", "main"));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Skipped_stuck_item_stays_on_its_branch_and_the_next_item_merges_with_real_git()
    {
        var git = new GitCliClient(TestJobs.Shared);
        var team = new Team { Titles = ["Not ekleme", "Not silme"], DevelopExit = n => n == 1 ? 1 : 0 };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team, git);
            var stuck = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));

            Assert.True(await _store.DropFeatureAsync("not-defteri", 1, Ct));
            var next = await _pipeline.AdvanceAsync("not-defteri", Ct);
            Assert.Equal((Stage.Spec, 2), (next?.Stage, next?.FeatureSeq));
            var jobs = await WaitForJobs("not-defteri", js => js.Any(MergedSeq(2)));

            Assert.Single(jobs, j => j.Stage == Stage.Merge);
            Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of(jobs, await _store.ListFeaturesAsync("not-defteri", Ct)));
            var dir = Dir("not-defteri");
            Assert.True(await git.IsCleanAsync(dir, Ct));
            var onMain = GitRaw.Run(dir, "ls-tree", "-r", "--name-only", "main").Split('\n');
            Assert.Contains("lib/f2.dart", onMain);
            Assert.DoesNotContain("lib/f1.dart", onMain);
            // Atlanan dal durur; ucundaki commit `main`'in geçmişinde yoktur.
            var tip = GitRaw.Run(dir, "rev-parse", "--verify", stuck.Branch!).Trim();
            Assert.Contains("lib/f1.dart", GitRaw.Run(dir, "ls-tree", "-r", "--name-only", tip).Split('\n'));
            Assert.DoesNotContain(tip, GitRaw.Run(dir, "log", "--format=%H", "main").Split('\n'));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Files_ignored_only_on_the_skipped_branch_do_not_reach_main_with_real_git()
    {
        var git = new GitCliClient(TestJobs.Shared);
        var team = new Team
        {
            Titles = ["Not ekleme", "Not silme"],
            DevelopExit = n => n == 1 ? 1 : 0,
            Extra = dir =>
            {
                File.WriteAllText(Path.Combine(dir, ".gitignore"), "uretilen/\n");
                Directory.CreateDirectory(Path.Combine(dir, "uretilen"));
                File.WriteAllText(Path.Combine(dir, "uretilen", "cikti.txt"), "uretildi");
            },
        };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team, git);
            var stuck = await WaitForLatest("not-defteri", Is(Stage.Develop, JobStatus.Failed));
            var dir = Dir("not-defteri");
            var main = GitRaw.Run(dir, "rev-parse", "main");

            // Risk gerçek: dalda temiz olan ağaç `main`'e geçilince kirlidir.
            Assert.Equal(stuck.Branch, await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            await git.CheckoutAsync(dir, "main", Ct);
            Assert.False(await git.IsCleanAsync(dir, Ct));
            await git.CheckoutAsync(dir, stuck.Branch!, Ct);

            Assert.True(await _store.DropFeatureAsync("not-defteri", 1, Ct));
            Assert.Equal(Stage.Spec, (await _pipeline.AdvanceAsync("not-defteri", Ct))?.Stage);
            var refused = await WaitForLatest("not-defteri", Is(Stage.Spec, JobStatus.Failed));

            Assert.Equal((2, JobWorker.LeftoverFilesMessage), (refused.FeatureSeq, refused.Error));
            Assert.Single(_runner.Specs, s => _runner.RoleRan(s) == "mimar-gorev.md");
            Assert.Equal(main, GitRaw.Run(dir, "rev-parse", "main"));
            Assert.Equal(stuck.Branch, await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            Assert.True(File.Exists(Path.Combine(dir, "uretilen", "cikti.txt")));

            // Kurucu dosyaları kaldırınca aynı iş yeniden denenir ve görev tanımı `main`'e üretilmiş dosya olmadan girer.
            Directory.Delete(Path.Combine(dir, "uretilen"), recursive: true);
            var retried = (await _store.CreateNextAsync(refused.Id, PipelineService.RetryOf(refused), Ct))!;
            _queue.Enqueue(retried.Id);
            Assert.Equal(JobStatus.Done, (await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
            var onMain = GitRaw.Run(dir, "ls-tree", "-r", "--name-only", "main").Split('\n');
            Assert.Contains("cikti/ozellikler/02-not-silme/gorev.md", onMain);
            Assert.DoesNotContain("uretilen/cikti.txt", onMain);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    // Doğrulaması tanımsız proje (#421): geliştirme koşusu `pubspec.yaml` bırakmaz, köprü hiçbir komut koşmaz; birleştirme kararı kurucudadır.

    [Fact]
    public async Task Clean_review_without_a_defined_verification_waits_at_the_merge_gate()
    {
        var team = new Team { Extra = dir => File.Delete(Path.Combine(dir, "pubspec.yaml")) };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.False(gate.Quality!.Passed);
            Assert.Equal(["Doğrulama koşulmadı."], gate.Quality.Issues);
            Assert.False(gate.Quality.Fixable);
            var events = await _store.ReadEventsAsync(gate.Id, 0, Ct);
            Assert.Equal((EventType.Gate, "birlestirme"), (events[^1].Type, events[^1].Text));
            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Single(jobs, j => j.Stage == Stage.Develop);
            Assert.Equal(JobStatus.Done, Assert.Single(jobs, j => j.Stage == Stage.Verify).Status);
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            Assert.Empty(_git.Merges);
            Assert.Empty(_commands.Calls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Approval_without_a_defined_verification_does_not_carry_over_to_the_next_item()
    {
        var team = new Team
        {
            Titles = ["Not ekleme", "Not silme"],
            Extra = dir => File.Delete(Path.Combine(dir, "pubspec.yaml")),
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var first = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));
            Assert.Equal(1, first.FeatureSeq);
            await Approve(first);
            Assert.Equal(Stage.Merge, (await _pipeline.AdvanceAsync("not-defteri", Ct))?.Stage);

            var jobs = await WaitForJobs("not-defteri", js => js[0].FeatureSeq == 2 && Is(Stage.Review, JobStatus.WaitingGate)(js[0]));

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.False(jobs[0].Quality!.Passed);
            Assert.Equal(["Doğrulama koşulmadı."], jobs[0].Quality!.Issues);
            Assert.False(jobs[0].Quality!.Fixable);
            Assert.True(MergedSeq(1)(Assert.Single(jobs, j => j.Stage == Stage.Merge)));
            var develops = Oldest(jobs, Stage.Develop);
            Assert.Equal([1, 2], develops.Select(d => d.FeatureSeq!.Value));
            Assert.Equal([(develops[0].Branch!, "merge: Not ekleme")], _git.Merges);
            Assert.Empty(_commands.Calls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Review_fix_without_a_defined_verification_returns_to_the_merge_gate()
    {
        var team = new Team
        {
            Review = n => n == 1 ? NeedsFix : Mergeable,
            Extra = dir => File.Delete(Path.Combine(dir, "pubspec.yaml")),
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.Equal(["Doğrulama koşulmadı."], gate.Quality!.Issues);
            Assert.False(gate.Quality.Fixable);
            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal([JobReason.Initial, JobReason.ReviewFix], Oldest(jobs, Stage.Develop).Select(d => d.Reason));
            Assert.Equal([JobStatus.Done, JobStatus.WaitingGate], Oldest(jobs, Stage.Review).Select(r => r.Status));
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            Assert.Empty(_git.Merges);
            Assert.Empty(_commands.Calls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Exhausted_review_fixes_without_a_defined_verification_show_both_issues_at_the_merge_gate()
    {
        var team = new Team
        {
            Review = _ => NeedsFix,
            Extra = dir => File.Delete(Path.Combine(dir, "pubspec.yaml")),
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await StartCompany("not-defteri", team);
            var gate = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));

            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
            Assert.False(gate.Quality!.Passed);
            Assert.Equal(["Doğrulama koşulmadı.", "İnceleyicinin hükmü: düzeltme gerekli."], gate.Quality.Issues);
            var jobs = await _store.ListAsync("not-defteri", Ct);
            Assert.Equal([JobReason.Initial, JobReason.ReviewFix, JobReason.ReviewFix], Oldest(jobs, Stage.Develop).Select(d => d.Reason));
            Assert.Equal(3, jobs.Count(j => j.Stage == Stage.Review));
            Assert.DoesNotContain(jobs, j => j.Stage == Stage.Merge);
            Assert.Empty(_git.Merges);
            Assert.Empty(_commands.Calls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }
}
