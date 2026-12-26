using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Application;

public sealed partial class JobWorkerTests : IDisposable
{
    private const string WipMessage = "wip: yarım kalan geliştirme";
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly TempDb _db = new();
    private readonly string _root = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "projeler-" + Guid.NewGuid().ToString("N"));
    private readonly FakeAgentRunner _runner = new();
    private readonly FakeGitClient _git = new();
    private readonly FakeCommandRunner _commands = new();
    private readonly IJobStore _store;
    private readonly JobQueue _queue = new();
    private readonly PipelineService _pipeline;
    private readonly BridgeOptions _options;

    public JobWorkerTests()
    {
        _store = _db.CreateStore();
        _options = new BridgeOptions
        {
            Token = new string('t', 32),
            ProjectsRoot = _root,
            RolesDir = Path.Combine(AppContext.BaseDirectory, "roles"),
            TemplatesDir = Path.Combine(AppContext.BaseDirectory, "templates", "proje"),
            TempDir = Path.Combine(_root, "_tmp"),
        };
        _pipeline = new PipelineService(_store, _queue, _options);
    }

    public void Dispose()
    {
        _db.Dispose();
        TempDir.ForceDelete(_root);
    }

    private JobWorker CreateWorker(IGitClient? git = null) =>
        new(_store, new EventHub(_store), _queue, _runner, git ?? _git, _pipeline, new Verifier(_commands), new ModelPolicy(_options), _options, NullLogger<JobWorker>.Instance);

    private string Dir(string projectId) => Path.Combine(_root, projectId);

    private static string BranchOf(Job develop) => "ozellik/" + develop.Id.ToString("N")[..8];

    /// <summary>Klasörü şablondan kurar, projeyi ve ilk (research) işini yazar; istenirse kuyruğa koyar.</summary>
    private async Task<Job> NewProject(string id = "deneme", string idea = "fikir", IGitClient? git = null, bool enqueue = true)
    {
        await new ProjectScaffolder(_options, git ?? _git).CreateAsync(Dir(id), id, idea, Ct);
        var job = (await _store.CreateProjectAsync(id, id, idea, Ct))!.Value.FirstJob;
        if (enqueue)
        {
            _queue.Enqueue(job.Id);
        }
        return job;
    }

    private async Task<Job> RunToEnd(string input = "fikir", string projectId = "deneme")
    {
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await NewProject(projectId, input);
            return await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private async Task<Job> WaitForStatus(Guid id, Func<JobStatus, bool> done)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (true)
        {
            var job = (await _store.GetAsync(id, Ct))!;
            if (done(job.Status))
            {
                return job;
            }
            Assert.True(DateTime.UtcNow < deadline, $"İş zamanında bitmedi; durum {job.Status}.");
            await Task.Delay(20);
        }
    }

    /// <summary>Projenin son işi koşulu sağlayana dek bekler.</summary>
    private async Task<Job> WaitForLatest(string projectId, Func<Job, bool> done)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (true)
        {
            var latest = (await _store.ListAsync(projectId, Ct)).FirstOrDefault();
            if (latest is not null && done(latest))
            {
                return latest;
            }
            Assert.True(DateTime.UtcNow < deadline, $"Proje zamanında ilerlemedi; son iş {latest?.Stage} {latest?.Status}.");
            await Task.Delay(20);
        }
    }

    private static Func<Job, bool> Is(Stage stage, JobStatus status) => j => j.Stage == stage && j.Status == status;

    private async Task Approve(Job job) =>
        Assert.NotNull(await _store.TryMoveAsync(job.Id, JobStatus.WaitingGate, JobStatus.Approved, new JobPatch(), "kullanici", EventType.Status, "Onaylandı.", Ct));

    private async Task Move(Job job, params JobStatus[] path)
    {
        var from = job.Status;
        foreach (var to in path)
        {
            Assert.NotNull(await _store.TryMoveAsync(job.Id, from, to, new JobPatch(), "kopru", EventType.Status, "elle", Ct));
            from = to;
        }
    }

    private static RunScript? WriteFileInDevelop(AgentRunSpec spec) =>
        FakeAgentRunner.RoleOf(spec) == "gelistirici.md"
            ? new RunScript(Act: dir =>
            {
                Directory.CreateDirectory(Path.Combine(dir, "lib"));
                File.WriteAllText(Path.Combine(dir, "lib", "ozellik.dart"), "void main() {}\n");
            })
            : null;

    /// <summary>
    /// Kapsam kapısına dek koşar, onaylar ve K4'ten kalan bir proje gibi maddesiz (FeatureSeq'siz) geliştirme işi açar;
    /// son işin oturmasını bekler. K5'te kapsam onayı kuruluşa gider; eski zincirin testleri bu yoldan sürer.
    /// </summary>
    private async Task<Job> RunThroughDevelop(string projectId, IGitClient? git = null)
    {
        await NewProject(projectId, "Serbest çalışanlar için fatura takibi", git);
        var scope = await WaitForLatest(projectId, Is(Stage.Scope, JobStatus.WaitingGate));
        await Approve(scope);
        var develop = await OldDevelop(scope);
        return await WaitForStatus(develop.Id, s => s is not (JobStatus.Queued or JobStatus.Running));
    }

    /// <summary>Onaylı kapsamın ardına maddesiz geliştirme işi açar ve kuyruğa koyar (K4 projesi).</summary>
    private async Task<Job> OldDevelop(Job scope)
    {
        var develop = (await _store.CreateNextAsync(scope.Id, new NextJob(Stage.Develop, scope.Input), Ct))!;
        _queue.Enqueue(develop.Id);
        return develop;
    }

    [Fact]
    public async Task Research_is_done_and_chains_to_scope_which_waits_at_kapsam_gate()
    {
        _runner.Lines = Samples.Lines("basit");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var research = await NewProject();
            var scope = await WaitForLatest("deneme", Is(Stage.Scope, JobStatus.WaitingGate));

            research = (await _store.GetAsync(research.Id, Ct))!;
            Assert.Equal(JobStatus.Done, research.Status);
            Assert.False(string.IsNullOrEmpty(research.Result));
            Assert.False(string.IsNullOrEmpty(research.SessionId));
            Assert.Equal(research.Result, File.ReadAllText(Path.Combine(Dir("deneme"), "cikti", "arastirma.md")));
            Assert.Equal(scope.Result, File.ReadAllText(Path.Combine(Dir("deneme"), "cikti", "kapsam.md")));
            Assert.Equal("fikir", scope.Input);

            var researchEvents = await _store.ReadEventsAsync(research.Id, 0, Ct);
            Assert.DoesNotContain(researchEvents, e => e.Type == EventType.Gate);
            Assert.Contains(researchEvents, e => e.Type == EventType.Message && e.Agent == "arastirmaci");
            Assert.DoesNotContain(researchEvents, e => e.Agent == "sef");
            Assert.Equal(Enumerable.Range(1, researchEvents.Count).Select(i => (long)i), researchEvents.Select(e => e.Seq));

            var scopeEvents = await _store.ReadEventsAsync(scope.Id, 0, Ct);
            var last = scopeEvents[^1];
            Assert.Equal(EventType.Gate, last.Type);
            Assert.Equal("kapsam", last.Text);
            Assert.Equal("kopru", last.Agent);
            Assert.Contains(scopeEvents, e => e.Type == EventType.Message && e.Agent == "sef");

            Assert.Equal(["chore: project skeleton", "docs: arastirma", "docs: kapsam"], _git.Commits.Select(c => c.Message));
            Assert.All(_git.Commits, c => Assert.Equal("main", c.Branch));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Full_chain_reaches_merge_through_two_gates()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = WriteFileInDevelop;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("fatura-takip");
            Assert.Equal(JobStatus.Done, develop.Status);
            var branch = BranchOf(develop);
            Assert.StartsWith("ozellik/", branch);

            var review = await WaitForLatest("fatura-takip", Is(Stage.Review, JobStatus.WaitingGate));
            var dir = Dir("fatura-takip");
            Assert.Equal(develop.Result, File.ReadAllText(Path.Combine(dir, "cikti", "gelistirme.md")));
            Assert.Equal($"sahte fark main...{branch}\n", File.ReadAllText(Path.Combine(dir, "cikti", "degisiklik.patch")));
            Assert.Equal(review.Result, File.ReadAllText(Path.Combine(dir, "cikti", "inceleme.md")));
            var reviewEvents = await _store.ReadEventsAsync(review.Id, 0, Ct);
            Assert.Equal((EventType.Gate, "birlestirme"), (reviewEvents[^1].Type, reviewEvents[^1].Text));
            Assert.Contains($"checkout {branch}", _git.Calls);

            await Approve(review);
            var merge = await _pipeline.AdvanceAsync("fatura-takip", Ct);
            Assert.Equal(Stage.Merge, merge?.Stage);
            merge = await WaitForStatus(merge!.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, merge.Status);
            var mergeEvents = await _store.ReadEventsAsync(merge.Id, 0, Ct);
            Assert.Contains(mergeEvents, e => e.Agent == "kopru" && e.Text == "Ana dala birleştirildi.");
            Assert.Equal([(branch, "merge: ilk özellik")], _git.Merges);
            Assert.Equal("main", _git.Branch);
            Assert.Equal(
                ["chore: project skeleton", "docs: arastirma", "docs: kapsam", "feat: ilk özellik", "docs: degisiklik", "chore: dogrulama", "docs: inceleme"],
                _git.Commits.Select(c => c.Message));
            Assert.Equal((branch, "chore: dogrulama"), _git.Commits[5]);
            Assert.Equal(4, _runner.Specs.Count);
            Assert.Equal([Stage.Research, Stage.Scope, Stage.Develop, Stage.Verify, Stage.Review, Stage.Merge],
                (await _store.ListAsync("fatura-takip", Ct)).Select(j => j.Stage).Reverse());
            Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));
            Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of(await _store.ListAsync("fatura-takip", Ct), []));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Each_stage_gets_its_tools_prompt_and_role_agent()
    {
        _runner.Lines = Samples.Lines("basit");
        var roles = new System.Collections.Concurrent.ConcurrentDictionary<AgentRunSpec, string>();
        _runner.Script = spec =>
        {
            roles[spec] = FakeAgentRunner.RoleOf(spec);
            return WriteFileInDevelop(spec);
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await RunThroughDevelop("fatura-takip");
            var review = await WaitForLatest("fatura-takip", Is(Stage.Review, JobStatus.WaitingGate));

            var byRole = _runner.Specs.ToDictionary(s => roles[s]);
            Assert.Equal(["arastirmaci.md", "sef.md", "gelistirici.md", "inceleyici.md"], _runner.Specs.Select(s => roles[s]));
            Assert.Equal("Read,Glob,Grep,WebSearch,WebFetch", string.Join(',', byRole["arastirmaci.md"].Tools));
            Assert.Equal("Read,Glob,Grep,WebSearch,WebFetch", string.Join(',', byRole["sef.md"].Tools));
            Assert.Equal("Read,Glob,Grep,Edit,Write,Bash", string.Join(',', byRole["gelistirici.md"].Tools));
            Assert.Equal("Read,Glob,Grep,Edit,Write,Bash(flutter *),Bash(dart *)", string.Join(',', byRole["gelistirici.md"].AllowedTools));
            Assert.Equal("Bash(flutter pub publish *),Bash(dart pub publish *)", string.Join(',', byRole["gelistirici.md"].DisallowedTools));
            Assert.Equal(TimeSpan.FromMinutes(45), byRole["gelistirici.md"].Timeout);
            Assert.Equal("Read,Glob,Grep", string.Join(',', byRole["inceleyici.md"].Tools));
            Assert.Equal("Read,Glob,Grep", string.Join(',', byRole["inceleyici.md"].AllowedTools));
            foreach (var forbidden in new[] { "Edit", "Write", "Bash" })
            {
                Assert.DoesNotContain(forbidden, byRole["inceleyici.md"].Tools);
            }
            foreach (var role in new[] { "arastirmaci.md", "sef.md", "inceleyici.md" })
            {
                Assert.Equal(TimeSpan.FromMinutes(30), byRole[role].Timeout);
                Assert.Empty(byRole[role].DisallowedTools);
            }
            foreach (var spec in _runner.Specs)
            {
                Assert.Equal("Serbest çalışanlar için fatura takibi\n\n" + JobWorker.StageDirective, spec.Prompt);
                Assert.Equal(Path.GetFullPath(Dir("fatura-takip")), spec.WorkingDirectory);
                Assert.False(File.Exists(spec.SystemPromptFile), "Sistem istemi dosyası koşudan sonra silinmeli.");
            }

            var jobs = (await _store.ListAsync("fatura-takip", Ct)).Reverse().Where(j => j.Stage != Stage.Verify).ToList();
            var expectedAgents = new[] { "arastirmaci", "sef", "gelistirici", "inceleyici" };
            for (var i = 0; i < expectedAgents.Length; i++)
            {
                var events = await _store.ReadEventsAsync(jobs[i].Id, 0, Ct);
                var agents = events.Where(e => e.Type is EventType.Message or EventType.Result).Select(e => e.Agent).Distinct();
                Assert.Equal([expectedAgents[i]], agents);
            }
            Assert.Equal(review.Id, jobs[^1].Id);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Develop_without_changes_fails_and_review_is_not_created()
    {
        _runner.Lines = Samples.Lines("basit");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("deneme");

            Assert.Equal(JobStatus.Failed, develop.Status);
            Assert.Equal("Geliştirici hiçbir değişiklik yapmadı.", develop.Error);
            Assert.Equal(BranchOf(develop), _git.Branch);
            Assert.Null(await _pipeline.AdvanceAsync("deneme", Ct));
            Assert.Equal(develop.Id, (await _store.ListAsync("deneme", Ct))[0].Id);
            Assert.True(await _git.IsCleanAsync(Dir("deneme"), Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Failed_develop_keeps_partial_work_on_branch_and_stays_there_and_retry_opens_new_branch_from_main()
    {
        var git = new GitCliClient(TestJobs.Shared);
        var developRuns = 0;
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec =>
        {
            if (FakeAgentRunner.RoleOf(spec) != "gelistirici.md")
            {
                return null;
            }
            return Interlocked.Increment(ref developRuns) == 1
                ? new RunScript(Lines: Samples.Lines("basit").Take(3).ToArray(), ExitCode: 1,
                    Act: dir =>
                    {
                        // Geliştirici dalda .gitignore ekler ve yok sayılan bir dosya üretir: main'de izlenmeyen dosya olarak kalırdı.
                        File.WriteAllText(Path.Combine(dir, ".gitignore"), "build/\n");
                        Directory.CreateDirectory(Path.Combine(dir, "build"));
                        File.WriteAllText(Path.Combine(dir, "build", "cikti.txt"), "uretildi");
                        File.WriteAllText(Path.Combine(dir, "yarim.dart"), "// yarım\n");
                    })
                : WriteFileInDevelop(spec);
        };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("deneme", git);
            var dir = Dir("deneme");

            Assert.Equal(JobStatus.Failed, develop.Status);
            Assert.StartsWith("Koşu sonuç vermeden bitti (çıkış kodu 1).", develop.Error);
            Assert.Equal(BranchOf(develop), await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            Assert.Equal("// yarım\n", File.ReadAllText(Path.Combine(dir, "yarim.dart")));
            Assert.Equal("// yarım\n", GitRaw.Run(dir, "show", $"{BranchOf(develop)}:yarim.dart"));
            Assert.Equal(WipMessage, GitRaw.Run(dir, "log", "-1", "--format=%s", BranchOf(develop)).Trim());
            Assert.Equal(develop.Id, (await _store.ListAsync("deneme", Ct))[0].Id);

            var retried = (await _store.CreateNextAsync(develop.Id, new NextJob(Stage.Develop, develop.Input), Ct))!;
            _queue.Enqueue(retried.Id);
            retried = await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, retried.Status);
            Assert.NotEqual(BranchOf(develop), BranchOf(retried));
            Assert.Equal(BranchOf(retried), await git.CurrentBranchAsync(dir, Ct));
            // Yeni dal main'den açılır: eski dalın yarım işi taşınmaz.
            Assert.Throws<InvalidOperationException>(() => GitRaw.Run(dir, "show", $"{BranchOf(retried)}:yarim.dart"));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Cancelled_develop_saves_wip_on_branch_and_stays_there()
    {
        var hold = new TaskCompletionSource();
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec => FakeAgentRunner.RoleOf(spec) == "gelistirici.md"
            ? new RunScript(HoldAfterFirstLine: hold.Task, Act: dir => File.WriteAllText(Path.Combine(dir, "yarim.dart"), "x"))
            : null;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await NewProject();
            var scope = await WaitForLatest("deneme", Is(Stage.Scope, JobStatus.WaitingGate));
            await Approve(scope);
            var develop = await OldDevelop(scope);
            await WaitForStatus(develop.Id, s => s == JobStatus.Running);
            await WaitUntil(() => _runner.Running == 1);

            Assert.True(_queue.TryCancel(develop.Id));

            Assert.Equal(JobStatus.Cancelled, (await WaitForStatus(develop.Id, s => s != JobStatus.Running)).Status);
            Assert.Equal(BranchOf(develop), _git.Branch);
            Assert.Equal((BranchOf(develop), WipMessage), _git.Commits[^1]);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Real_git_end_to_end_merges_the_feature_into_main()
    {
        var git = new GitCliClient(TestJobs.Shared);
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = WriteFileInDevelop;
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("not-defteri", git);
            Assert.Equal(JobStatus.Done, develop.Status);
            var review = await WaitForLatest("not-defteri", Is(Stage.Review, JobStatus.WaitingGate));
            var dir = Dir("not-defteri");
            Assert.Equal(BranchOf(develop), await git.CurrentBranchAsync(dir, Ct));
            Assert.Contains("lib/ozellik.dart", File.ReadAllText(Path.Combine(dir, "cikti", "degisiklik.patch")));

            await Approve(review);
            var merge = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;
            merge = await WaitForStatus(merge.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, merge.Status);
            Assert.Equal("main", await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            Assert.Equal("void main() {}\n", GitRaw.Run(dir, "show", "main:lib/ozellik.dart"));
            Assert.Equal("merge: ilk özellik", GitRaw.Run(dir, "log", "-1", "--format=%s", "main").Trim());
            Assert.Equal(2, GitRaw.Run(dir, "log", "-1", "--format=%P", "main").Trim().Split(' ').Length);
            foreach (var file in new[] { "arastirma.md", "kapsam.md", "gelistirme.md", "degisiklik.patch", "inceleme.md" })
            {
                Assert.True(File.Exists(Path.Combine(dir, "cikti", file)), file);
            }
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private static RunScript? WriteFlutterProjectInDevelop(AgentRunSpec spec) =>
        FakeAgentRunner.RoleOf(spec) == "gelistirici.md"
            ? new RunScript(Act: dir =>
            {
                Directory.CreateDirectory(Path.Combine(dir, "lib"));
                File.WriteAllText(Path.Combine(dir, "lib", "main.dart"), "void main() {}\n");
                File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), "name: deneme\n");
            })
            : null;

    [Fact]
    public async Task Verify_passes_commits_report_and_lock_on_branch_then_review_reaches_gate()
    {
        var git = new GitCliClient(TestJobs.Shared);
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = WriteFlutterProjectInDevelop;
        _commands.Handler = (dir, command) =>
        {
            if (command == "flutter pub get")
            {
                File.WriteAllText(Path.Combine(dir, "pubspec.lock"), "# kilit\n");
            }
            return new CommandResult(0, command == "flutter test" ? FakeCommandRunner.PassingTestOutput : command + " tamam");
        };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("sayac", git);
            Assert.Equal(JobStatus.Done, develop.Status);
            var review = await WaitForLatest("sayac", Is(Stage.Review, JobStatus.WaitingGate));
            var verify = (await _store.ListAsync("sayac", Ct)).Single(j => j.Stage == Stage.Verify);
            var dir = Dir("sayac");
            var branch = BranchOf(develop);

            Assert.Equal(JobStatus.Done, verify.Status);
            Assert.Equal(["flutter pub get", "flutter analyze", "flutter test", "flutter build apk --debug"], _commands.Calls);
            var events = await _store.ReadEventsAsync(verify.Id, 0, Ct);
            Assert.Equal(["flutter pub get: geçti", "flutter analyze: geçti", "flutter test: geçti", "flutter build apk --debug: geçti"],
                events.Where(e => e.Type == EventType.Tool).Select(e => e.Text));
            Assert.All(events, e => Assert.Equal("kopru", e.Agent));
            var report = GitRaw.Run(dir, "show", $"{branch}:cikti/dogrulama.md");
            Assert.Contains("Sonuç: geçti.", report);
            Assert.Equal(verify.Result, report);
            Assert.Equal("# kilit\n", GitRaw.Run(dir, "show", $"{branch}:pubspec.lock"));
            Assert.Contains("chore: dogrulama", GitRaw.Run(dir, "log", "--format=%s", branch));
            Assert.DoesNotContain("chore: dogrulama", GitRaw.Run(dir, "log", "--format=%s", "main"));
            Assert.True(await git.IsCleanAsync(dir, Ct));
            Assert.True(review.CreatedAt >= verify.UpdatedAt);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Failed_verify_fails_job_creates_no_review_and_retry_runs_verify_again()
    {
        var git = new GitCliClient(TestJobs.Shared);
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = WriteFlutterProjectInDevelop;
        var testsPass = false;
        _commands.Handler = (_, command) => command == "flutter test" && !testsPass
            ? new CommandResult(1, string.Join("\n", Enumerable.Range(1, 100).Select(i => $"satır {i}")) + "\nSome tests failed.")
            : new CommandResult(0, command == "flutter test" ? FakeCommandRunner.PassingTestOutput : "");
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            await RunThroughDevelop("sayac", git);
            var verify = await WaitForLatest("sayac", Is(Stage.Verify, JobStatus.Failed));
            var dir = Dir("sayac");

            Assert.StartsWith("Doğrulama başarısız: flutter test\n", verify.Error);
            Assert.EndsWith("Some tests failed.", verify.Error);
            Assert.DoesNotContain("satır 60\n", verify.Error);
            Assert.Null(await _pipeline.AdvanceAsync("sayac", Ct));
            Assert.DoesNotContain(await _store.ListAsync("sayac", Ct), j => j.Stage == Stage.Review);
            Assert.Equal(ProjectPhase.Failed, ProjectPhases.Of(await _store.ListAsync("sayac", Ct), []));
            var events = await _store.ReadEventsAsync(verify.Id, 0, Ct);
            Assert.Contains(events, e => e.Type == EventType.Tool && e.Text == "flutter test: başarısız (çıkış 1)");
            Assert.StartsWith("ozellik/", await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));

            // Yeniden deneme aynı aşamayı (verify) açar; testler artık geçiyor.
            testsPass = true;
            var retried = (await _store.CreateNextAsync(verify.Id, new NextJob(Stage.Verify, verify.Input), Ct))!;
            _queue.Enqueue(retried.Id);
            await WaitForLatest("sayac", Is(Stage.Review, JobStatus.WaitingGate));
            Assert.Equal(JobStatus.Done, (await _store.GetAsync(retried.Id, Ct))!.Status);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Files_ignored_only_on_the_branch_do_not_block_review()
    {
        // K2b gerçek koşusu: geliştirici `android/.gitignore` ekledi; `flutter pub get` yalnız o dalda yok sayılan dosyalar üretti.
        var git = new GitCliClient(TestJobs.Shared);
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec => FakeAgentRunner.RoleOf(spec) == "gelistirici.md"
            ? new RunScript(Act: dir =>
            {
                File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), "name: deneme\n");
                Directory.CreateDirectory(Path.Combine(dir, "android"));
                File.WriteAllText(Path.Combine(dir, "android", ".gitignore"), "local.properties\n");
            })
            : null;
        _commands.Handler = (dir, command) =>
        {
            if (command == "flutter pub get")
            {
                File.WriteAllText(Path.Combine(dir, "android", "local.properties"), "sdk.dir=x\n");
            }
            return new CommandResult(0, command == "flutter test" ? FakeCommandRunner.PassingTestOutput : "");
        };
        var worker = CreateWorker(git);
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("sayac", git);
            await WaitForLatest("sayac", Is(Stage.Review, JobStatus.WaitingGate));

            var dir = Dir("sayac");
            Assert.Equal(BranchOf(develop), await git.CurrentBranchAsync(dir, Ct));
            Assert.True(await git.IsCleanAsync(dir, Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Verify_without_pubspec_warns_and_is_done()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = WriteFileInDevelop;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await RunThroughDevelop("deneme");
            await WaitForLatest("deneme", Is(Stage.Review, JobStatus.WaitingGate));
            var verify = (await _store.ListAsync("deneme", Ct)).Single(j => j.Stage == Stage.Verify);

            Assert.Equal(JobStatus.Done, verify.Status);
            Assert.Empty(_commands.Calls);
            var events = await _store.ReadEventsAsync(verify.Id, 0, Ct);
            Assert.Contains(events, e => e.Agent == "kopru" && e.Text == "Doğrulama komutu tanımlı değil; testler koşulmadı.");
            Assert.Contains("Doğrulama komutu tanımlı değil", File.ReadAllText(Path.Combine(Dir("deneme"), "cikti", "dogrulama.md")));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Rejected_scope_does_not_advance()
    {
        _runner.Lines = Samples.Lines("basit");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await NewProject();
            var scope = await WaitForLatest("deneme", Is(Stage.Scope, JobStatus.WaitingGate));
            await _store.TryMoveAsync(scope.Id, JobStatus.WaitingGate, JobStatus.Rejected, new JobPatch(DecisionNote: "hayır"), "kullanici", EventType.Status, "Reddedildi: hayır", Ct);

            Assert.Null(await _pipeline.AdvanceAsync("deneme", Ct));
            Assert.Equal(2, (await _store.ListAsync("deneme", Ct)).Count);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Git_failure_fails_job_with_git_message()
    {
        _runner.Lines = Samples.Lines("basit");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await NewProject(enqueue: false);
            _git.FailWhen = method => method == nameof(IGitClient.CommitAllAsync);
            _queue.Enqueue(job.Id);

            job = await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, job.Status);
            Assert.Equal("Git işlemi başarısız: sahte hata", job.Error);
            Assert.Single((await _store.ListAsync("deneme", Ct)));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Missing_project_folder_fails_without_running()
    {
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = (await _store.CreateProjectAsync("klasorsuz", "Klasörsüz", "fikir", Ct))!.Value.FirstJob;
            _queue.Enqueue(job.Id);

            job = await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, job.Status);
            Assert.Equal("Proje klasörü bulunamadı ya da git deposu değil.", job.Error);
            Assert.Empty(_runner.Specs);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Dirty_tree_before_research_fails_without_running()
    {
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await NewProject(enqueue: false);
            File.WriteAllText(Path.Combine(Dir("deneme"), "kirli.txt"), "x");
            _queue.Enqueue(job.Id);

            job = await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, job.Status);
            Assert.Equal("Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı.", job.Error);
            Assert.Empty(_runner.Specs);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Theory]
    [InlineData(1, null)]
    [InlineData(0, null)]
    [InlineData(0, """{"type":"result","is_error":false,"result":""")]
    public async Task Exit_without_result_line_fails_without_gate(int exitCode, string? malformedResult)
    {
        var lines = Samples.Lines("basit").Take(3).ToList();
        if (malformedResult is not null)
        {
            lines.Add(malformedResult);
        }
        _runner.Lines = lines;
        _runner.ExitCode = exitCode;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith($"Koşu sonuç vermeden bitti (çıkış kodu {exitCode}).", job.Error);
        var events = await AssertNoResultOrAdvancement(job);
        Assert.DoesNotContain(events, e => e.Type == EventType.Result);
        Assert.Equal(EventType.Error, events[^1].Type);
    }

    [Fact]
    public async Task Expired_login_fails_with_login_message()
    {
        _runner.Lines = Samples.Lines("giris-yok");
        _runner.ExitCode = 1;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith(FailureMessages.LoginExpired + "\n", job.Error);
        Assert.Contains("Ajan hata bildirdi: Failed to authenticate", job.Error);
        Assert.Null(job.Result);
    }

    [Fact]
    public async Task Error_result_with_zero_exit_still_fails()
    {
        _runner.Lines = Samples.Lines("giris-yok");
        _runner.ExitCode = 0;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.Contains("Ajan hata bildirdi:", job.Error);
    }

    [Fact]
    public async Task Quota_error_result_with_zero_exit_fails_without_retry_or_advancement()
    {
        _runner.Lines = ["""{"type":"result","is_error":true,"result":"Sentetik kota sınırı aşıldı."}"""];
        _runner.ExitCode = 0;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.Equal("Ajan hata bildirdi: Sentetik kota sınırı aşıldı.", job.Error);
        await AssertNoResultOrAdvancement(job);
        Assert.Single(_runner.Specs);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Invalid_last_result_with_zero_exit_fails_without_advancement(bool followsValidResult)
    {
        const string rawResult = "sentetik ham sonuç";
        const string error = "Sağlayıcı sonuç kaydında is_error alanı boolean olmalıdır.";
        var invalid = $$"""
            {
              "type":"result","is_error":"false","result":"{{rawResult}}",
              "session_id":"ham-oturum","usage":{"input_tokens":31}
            }
            """;
        _runner.Lines = followsValidResult ? [.. FakeAgentRunner.ResultLines("önceki geçerli sonuç"), invalid] : [invalid];
        _runner.ExitCode = 0;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.Equal($"Ajan hata bildirdi: {error}", job.Error);
        Assert.Null(job.Usage);
        Assert.NotEqual("ham-oturum", job.SessionId);
        var events = await AssertNoResultOrAdvancement(job);
        Assert.DoesNotContain(events, e => e.Text.Contains(rawResult, StringComparison.Ordinal));
        Assert.Equal(followsValidResult, events.Any(e => e.Type == EventType.Result));
        Assert.Contains(events, e => e is { Agent: "arastirmaci", Type: EventType.Error } && e.Text == error);
        Assert.Single(_runner.Specs);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Timeout_fails_with_timeout_message(bool emitsSuccessfulResult)
    {
        var lines = Samples.Lines("basit");
        _runner.Lines = emitsSuccessfulResult ? lines.ToArray() : lines.Take(3).ToArray();
        _runner.ThrowAfterLines = new TimeoutException();

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith("Koşu 30 dakikayı aştı ve durduruldu.", job.Error);
        var events = await AssertNoResultOrAdvancement(job);
        Assert.Equal(emitsSuccessfulResult, events.Any(e => e.Type == EventType.Result));
    }

    [Fact]
    public async Task Stderr_is_appended_to_error_and_cut_to_500()
    {
        _runner.Lines = [];
        _runner.ExitCode = 2;
        _runner.LastStderr = "boom " + new string('x', 1000);

        var job = await RunToEnd();

        Assert.StartsWith("Koşu sonuç vermeden bitti (çıkış kodu 2).", job.Error);
        Assert.Contains("boom", job.Error);
        Assert.True(job.Error!.Length <= "Koşu sonuç vermeden bitti (çıkış kodu 2).".Length + 1 + 500);
    }

    [Fact]
    public async Task Second_job_does_not_start_before_first_finishes()
    {
        var release = new TaskCompletionSource();
        _runner.Lines = Samples.Lines("basit");
        _runner.HoldAfterFirstLine = release.Task;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var first = await NewProject("a", "1", enqueue: false);
            var second = await NewProject("b", "2", enqueue: false);
            _queue.Enqueue(first.Id);
            _queue.Enqueue(second.Id);

            await WaitForStatus(first.Id, s => s == JobStatus.Running);
            await Task.Delay(200);
            Assert.Equal(JobStatus.Queued, (await _store.GetAsync(second.Id, Ct))!.Status);
            Assert.Equal(1, _runner.Running);

            release.SetResult();
            Assert.Equal(JobStatus.Done, (await WaitForStatus(first.Id, s => s != JobStatus.Running)).Status);
            Assert.Equal(JobStatus.Done, (await WaitForStatus(second.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Cancel_during_run_cancels_job()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await NewProject("a", "1");
            await WaitForStatus(job.Id, s => s == JobStatus.Running);
            await WaitUntil(() => Volatile.Read(ref _runner.Running) == 1);

            Assert.True(_queue.TryCancel(job.Id));

            job = await WaitForStatus(job.Id, s => s != JobStatus.Running);
            Assert.Equal(JobStatus.Cancelled, job.Status);
            Assert.False(_queue.TryCancel(job.Id));
            Assert.Null(await _pipeline.AdvanceAsync("a", Ct));
            await AssertNoResultOrAdvancement(job);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private async Task<IReadOnlyList<BridgeEvent>> AssertNoResultOrAdvancement(Job job)
    {
        Assert.Null(job.Result);
        var events = await _store.ReadEventsAsync(job.Id, 0, Ct);
        Assert.DoesNotContain(events, e => e.Type == EventType.Gate);
        Assert.Equal(job.Id, Assert.Single(await _store.ListAsync(job.ProjectId, Ct)).Id);
        return events;
    }

    [Fact]
    public async Task Startup_fails_running_jobs_and_requeues_queued_jobs()
    {
        var stale = await NewProject("a", "eski", enqueue: false);
        await Move(stale, JobStatus.Running);
        var waiting = await NewProject("b", "bekleyen", enqueue: false);
        _runner.Lines = Samples.Lines("basit");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var failed = await WaitForStatus(stale.Id, s => s != JobStatus.Running);
            Assert.Equal(JobStatus.Failed, failed.Status);
            Assert.Equal("Köprü yeniden başladı, koşu yarıda kaldı.", failed.Error);
            Assert.Equal(JobStatus.Done, (await WaitForStatus(waiting.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
            Assert.Null(await _pipeline.AdvanceAsync("a", Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Startup_advances_project_whose_research_is_done()
    {
        var research = await NewProject(enqueue: false);
        await Move(research, JobStatus.Running, JobStatus.Done);
        _runner.Lines = Samples.Lines("basit");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await WaitForLatest("deneme", Is(Stage.Scope, JobStatus.WaitingGate));
            Assert.Equal(2, (await _store.ListAsync("deneme", Ct)).Count);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Next_job_that_cannot_be_created_leaves_research_done_and_a_restart_opens_one_scope()
    {
        _runner.Lines = Samples.Lines("basit");
        var store = new FailingNextStore(_store) { Failing = true };
        var pipeline = new PipelineService(store, _queue, _options);
        JobWorker NewWorker() =>
            new(store, new EventHub(store), _queue, _runner, _git, pipeline, new Verifier(_commands), new ModelPolicy(_options), _options, NullLogger<JobWorker>.Instance);
        Task WaitForFailedCalls(int count) => ProgressWait.UntilAsync(
            () => Task.FromResult(store.FailedCalls), n => n >= count, n => n.ToString(), n => $"Beklenen düşen çağrı {count}, görülen {n}.");

        var first = NewWorker();
        await first.StartAsync(Ct);
        try
        {
            var research = await NewProject();
            await WaitForFailedCalls(1);

            Assert.Equal(JobStatus.Done, (await _store.GetAsync(research.Id, Ct))!.Status);
            var jobs = await _store.ListAsync("deneme", Ct);
            Assert.Equal(research.Id, Assert.Single(jobs).Id);
            Assert.Equal(ProjectPhase.Working, ProjectPhases.Of(jobs, []));

            // İşçi ayakta: sonraki projenin araştırması da biter.
            var other = await NewProject("ikinci");
            await WaitForFailedCalls(2);
            Assert.Equal(JobStatus.Done, (await _store.GetAsync(other.Id, Ct))!.Status);
            Assert.False(first.ExecuteTask!.IsCompleted);
        }
        finally
        {
            await first.StopAsync(Ct);
        }

        store.Failing = false;
        var second = NewWorker();
        await second.StartAsync(Ct);
        try
        {
            foreach (var id in new[] { "deneme", "ikinci" })
            {
                await WaitForLatest(id, Is(Stage.Scope, JobStatus.WaitingGate));
            }
            foreach (var id in new[] { "deneme", "ikinci" })
            {
                Assert.Equal([Stage.Research, Stage.Scope], (await _store.ListAsync(id, Ct)).Select(j => j.Stage).Reverse());
            }
            Assert.Equal(2, _runner.Specs.Count(s => _runner.RoleRan(s) == "arastirmaci.md"));
            Assert.Equal(2, store.FailedCalls);
        }
        finally
        {
            await second.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Startup_advances_project_whose_scope_is_approved()
    {
        var research = await NewProject(enqueue: false);
        await Move(research, JobStatus.Running, JobStatus.Done);
        var scope = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Scope, "fikir"), Ct))!;
        await Move(scope, JobStatus.Running, JobStatus.WaitingGate, JobStatus.Approved);
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar();

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            // Sözleşme değişti: kapsam onayı artık kuruluşa (plan) gider.
            await WaitForLatest("deneme", Is(Stage.Plan, JobStatus.WaitingGate));
            var stages = (await _store.ListAsync("deneme", Ct)).Select(j => j.Stage).Reverse();
            Assert.Equal([Stage.Research, Stage.Scope, Stage.Plan], stages);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Startup_saves_interrupted_develop_on_branch_and_stays_there()
    {
        var research = await NewProject(enqueue: false);
        await Move(research, JobStatus.Running, JobStatus.Done);
        var scope = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Scope, "fikir"), Ct))!;
        await Move(scope, JobStatus.Running, JobStatus.WaitingGate, JobStatus.Approved);
        var develop = (await _store.CreateNextAsync(scope.Id, new NextJob(Stage.Develop, "fikir"), Ct))!;
        await Move(develop, JobStatus.Running);
        _git.SetBranch(BranchOf(develop));
        File.WriteAllText(Path.Combine(Dir("deneme"), "yarim.dart"), "x");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var failed = await WaitForStatus(develop.Id, s => s != JobStatus.Running);

            Assert.Equal(JobStatus.Failed, failed.Status);
            Assert.Equal("Köprü yeniden başladı, koşu yarıda kaldı.", failed.Error);
            await WaitUntil(() => _git.Commits.Contains((BranchOf(develop), WipMessage)));
            Assert.Equal(BranchOf(develop), _git.Branch);
            Assert.Empty(_runner.Specs);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Theory]
    [InlineData("arastirmaci.md")]
    [InlineData("sef.md")]
    [InlineData("mimar-plan.md")]
    [InlineData("mimar-gorev.md")]
    [InlineData("gelistirici.md")]
    [InlineData("inceleyici.md")]
    public void System_prompt_is_rules_blank_line_role_without_bom(string role)
    {
        var path = JobWorker.WriteSystemPrompt(_options, Guid.NewGuid(), role);
        try
        {
            var bytes = File.ReadAllBytes(path);
            Assert.False(bytes.Length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF);
            var rules = File.ReadAllText(Path.Combine(_options.RolesDir, "degismez-kurallar.md"));
            var roleText = File.ReadAllText(Path.Combine(_options.RolesDir, role));
            Assert.Equal(rules.TrimEnd() + "\n\n" + roleText, File.ReadAllText(path));
        }
        finally
        {
            File.Delete(path);
        }
    }

    [Theory]
    [InlineData("../x")]
    [InlineData("A")]
    public async Task Invalid_project_id_fails_without_running(string projectId)
    {
        _runner.Lines = Samples.Lines("basit");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await _store.CreateAsync(projectId, Stage.Research, "x", Ct);
            _queue.Enqueue(job.Id);

            job = await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, job.Status);
            Assert.Equal("Proje kimliği geçersiz.", job.Error);
            Assert.Empty(_runner.Specs);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private static async Task WaitUntil(Func<bool> condition)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (!condition())
        {
            Assert.True(DateTime.UtcNow < deadline, "Koşul zamanında sağlanmadı.");
            await Task.Delay(20);
        }
    }

    [Fact]
    public async Task Research_run_gets_sonnet_and_done_job_keeps_usage()
    {
        _runner.Lines = Samples.Lines("basit");

        var job = await RunToEnd();

        Assert.Equal("sonnet", _runner.Specs[0].Model);
        Assert.Equal(new RunUsage("claude-opus-5-5", 2, 410, 17425, 20627, 0.176709m, 5036, 1), job.Usage);
    }

    [Fact]
    public async Task Job_model_overrides_the_role_default()
    {
        _runner.Lines = Samples.Lines("basit");
        var developModels = new System.Collections.Concurrent.ConcurrentBag<string?>();
        _runner.Script = spec =>
        {
            if (FakeAgentRunner.RoleOf(spec) == "gelistirici.md")
            {
                developModels.Add(spec.Model);
            }
            return WriteFileInDevelop(spec);
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await NewProject("opus-is", "fikir");
            var scope = await WaitForLatest("opus-is", Is(Stage.Scope, JobStatus.WaitingGate));
            await Approve(scope);
            var develop = await _store.CreateNextAsync(scope.Id, new NextJob(Stage.Develop, "fikir", Model: "opus"), Ct);
            _queue.Enqueue(develop!.Id);
            await WaitForStatus(develop.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal("opus", Assert.Single(developModels));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Failed_run_with_error_result_line_still_stores_usage()
    {
        _runner.Lines = Samples.Lines("giris-yok");
        _runner.ExitCode = 0;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.NotNull(job.Usage);
    }

    private static string Fixture(string name) => File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", name));

    private const string PlanPrompt = "Serbest çalışanlar için fatura takibi\n\nKuruluş: mimariyi ve yol haritasını yaz.";

    /// <summary>Mimar koşuları verilen belgeleri döner; geliştirici (Görev 6'ya dek) hata koduyla biter.</summary>
    private static Func<AgentRunSpec, RunScript?> Mimar(string? plan = null, string? gorev = null) => spec => FakeAgentRunner.RoleOf(spec) switch
    {
        "mimar-plan.md" => new RunScript(FakeAgentRunner.ResultLines(plan ?? Fixture("plan-ornek.md"))),
        "mimar-gorev.md" => new RunScript(FakeAgentRunner.ResultLines(gorev ?? Fixture("gorev-ornek.md"))),
        "gelistirici.md" => new RunScript(ExitCode: 1),
        _ => null,
    };

    /// <summary>Kapsam kapısına dek koşar, onaylar ve zinciri ilerletir; kuruluş işinin oturmasını bekler.</summary>
    private async Task<Job> RunThroughPlan(string projectId = "not-defteri")
    {
        await NewProject(projectId, "Serbest çalışanlar için fatura takibi");
        var scope = await WaitForLatest(projectId, Is(Stage.Scope, JobStatus.WaitingGate));
        await Approve(scope);
        var plan = await _pipeline.AdvanceAsync(projectId, Ct);
        Assert.Equal(Stage.Plan, plan?.Stage);
        return await WaitForStatus(plan!.Id, s => s is not (JobStatus.Queued or JobStatus.Running));
    }

    [Fact]
    public async Task Scope_approval_runs_architect_plan_writes_documents_and_roadmap_and_waits_at_plan_gate()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar();
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();

            Assert.Equal(JobStatus.WaitingGate, plan.Status);
            var spec = _runner.Specs[^1];
            Assert.Equal("mimar-plan.md", _runner.RoleRan(spec));
            Assert.Equal("Read,Glob,Grep", string.Join(',', spec.Tools));
            Assert.Equal("Read,Glob,Grep", string.Join(',', spec.AllowedTools));
            Assert.Empty(spec.DisallowedTools);
            Assert.Equal("opus", spec.Model);
            Assert.Equal(PlanPrompt, spec.Prompt);

            var dir = Dir("not-defteri");
            var mimari = File.ReadAllText(Path.Combine(dir, "cikti", "mimari.md"));
            var yol = File.ReadAllText(Path.Combine(dir, "cikti", "yol-haritasi.md"));
            var kararlar = File.ReadAllText(Path.Combine(dir, "cikti", "kararlar.md"));
            Assert.StartsWith("# Mimari", mimari);
            Assert.DoesNotContain("# Yol haritası", mimari);
            Assert.StartsWith("# Yol haritası", yol);
            Assert.Contains("### Kuruluş", kararlar);
            Assert.Contains("Durum `ChangeNotifier` ile yönetilir", kararlar);
            Assert.Equal(("main", "docs: plan"), _git.Commits[^1]);
            Assert.True(await _git.IsCleanAsync(dir, Ct));

            var features = await _store.ListFeaturesAsync("not-defteri", Ct);
            Assert.Equal(4, features.Count);
            Assert.Equal("Not ekleme ekranı", features[0].Title);

            var events = await _store.ReadEventsAsync(plan.Id, 0, Ct);
            Assert.Equal((EventType.Gate, "plan"), (events[^1].Type, events[^1].Text));
            Assert.Contains(events, e => e.Type == EventType.Result && e.Agent == "mimar");
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Plan_without_roadmap_heading_fails_writes_no_roadmap_and_retry_runs_plan_again()
    {
        _runner.Lines = Samples.Lines("basit");
        var broken = true;
        _runner.Script = spec => FakeAgentRunner.RoleOf(spec) == "mimar-plan.md" && broken
            ? new RunScript(FakeAgentRunner.ResultLines("# Mimari\n\n## Teknoloji\n- Flutter\n"))
            : Mimar()(spec);
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();

            Assert.Equal(JobStatus.Failed, plan.Status);
            Assert.Equal("Mimar çıktısında `# Yol haritası` başlığı yok.", plan.Error);
            Assert.Empty(await _store.ListFeaturesAsync("not-defteri", Ct));
            Assert.False(File.Exists(Path.Combine(Dir("not-defteri"), "cikti", "mimari.md")));
            Assert.DoesNotContain(_git.Commits, c => c.Message == "docs: plan");
            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));

            broken = false;
            var retried = (await _store.CreateNextAsync(plan.Id, new NextJob(Stage.Plan, plan.Input), Ct))!;
            _queue.Enqueue(retried.Id);
            var again = await WaitForStatus(retried.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.WaitingGate, again.Status);
            Assert.Equal(4, (await _store.ListFeaturesAsync("not-defteri", Ct)).Count);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Plan_approval_runs_spec_for_item_one_commits_task_and_opens_develop()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar();
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();
            await Approve(plan);
            var spec = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;
            Assert.Equal(Stage.Spec, spec.Stage);
            Assert.Equal(1, spec.FeatureSeq);

            var develop = await WaitForLatest("not-defteri", j => j.Stage == Stage.Develop);
            spec = (await _store.GetAsync(spec.Id, Ct))!;
            Assert.Equal(JobStatus.Done, spec.Status);
            var gorev = Path.Combine(Dir("not-defteri"), "cikti", "ozellikler", "01-not-ekleme-ekrani", "gorev.md");
            Assert.Equal(Fixture("gorev-ornek.md"), File.ReadAllText(gorev));
            Assert.Contains(("main", "docs: gorev 01"), _git.Commits);
            Assert.True(File.Exists(Path.Combine(Dir("not-defteri"), "cikti", "kararlar.md")));

            var specRun = _runner.Specs.Single(s => _runner.RoleRan(s) == "mimar-gorev.md");
            Assert.Equal("opus", specRun.Model);
            Assert.Equal("Read,Glob,Grep", string.Join(',', specRun.Tools));
            Assert.StartsWith("Sıradaki iş 1 (özellik): Not ekleme ekranı. Özet: ", specRun.Prompt);
            Assert.Contains("İşin klasörü: cikti/ozellikler/01-not-ekleme-ekrani\nSon inceleme: yok", specRun.Prompt);

            Assert.Equal(1, develop.FeatureSeq);
            Assert.Equal(JobReason.Initial, develop.Reason);
            Assert.Equal("ozellik/01-" + develop.Id.ToString("N")[..8], develop.Branch);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Spec_with_leading_whitespace_is_written_trimmed()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar(gorev: "﻿\n\n  " + Fixture("gorev-ornek.md"));
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();
            await Approve(plan);
            var spec = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;

            spec = await WaitForStatus(spec.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, spec.Status);
            var gorev = Path.Combine(Dir("not-defteri"), "cikti", "ozellikler", "01-not-ekleme-ekrani", "gorev.md");
            Assert.Equal(Fixture("gorev-ornek.md"), File.ReadAllText(gorev));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Plan_whose_commit_fails_writes_no_roadmap()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar();
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await NewProject("not-defteri", "Serbest çalışanlar için fatura takibi");
            var scope = await WaitForLatest("not-defteri", Is(Stage.Scope, JobStatus.WaitingGate));
            await Approve(scope);
            _git.FailWhen = method => method == nameof(IGitClient.CommitAllAsync);
            var plan = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;

            plan = await WaitForStatus(plan.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, plan.Status);
            Assert.StartsWith("Git işlemi başarısız", plan.Error);
            Assert.Empty(await _store.ListFeaturesAsync("not-defteri", Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Spec_after_a_preamble_writes_only_the_document_and_keeps_the_whole_result()
    {
        _runner.Lines = Samples.Lines("basit");
        var preamble = "Gerekli dosyaları okudum; görev tanımı aşağıda.\n\n";
        _runner.Script = Mimar(gorev: preamble + Fixture("gorev-ornek.md"));
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();
            await Approve(plan);
            var spec = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;

            spec = await WaitForStatus(spec.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Done, spec.Status);
            var gorev = Path.Combine(Dir("not-defteri"), "cikti", "ozellikler", "01-not-ekleme-ekrani", "gorev.md");
            Assert.Equal(Fixture("gorev-ornek.md"), File.ReadAllText(gorev));
            Assert.StartsWith(preamble, spec.Result);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Spec_without_a_task_heading_outside_a_fence_fails()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = Mimar(gorev: "Tamam, görevi yazdım.\n## Amaç\nx\n\n```\n# Görev: x\n\n## Kabul ölçütleri\n1. a\n```\n");
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var plan = await RunThroughPlan();
            await Approve(plan);
            var spec = (await _pipeline.AdvanceAsync("not-defteri", Ct))!;

            spec = await WaitForStatus(spec.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

            Assert.Equal(JobStatus.Failed, spec.Status);
            Assert.Equal("Görev tanımı beklenen biçimde değil. Belgede içi dolu bir \"## Kabul ölçütleri\" bölümü bulunmalı.", spec.Error);
            Assert.False(Directory.Exists(Path.Combine(Dir("not-defteri"), "cikti", "ozellikler")));
            Assert.Null(await _pipeline.AdvanceAsync("not-defteri", Ct));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }
}
