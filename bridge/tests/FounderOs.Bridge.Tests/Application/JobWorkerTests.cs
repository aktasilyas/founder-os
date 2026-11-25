using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Application;

public sealed class JobWorkerTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly TempDb _db = new();
    private readonly string _root = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "projeler-" + Guid.NewGuid().ToString("N"));
    private readonly FakeAgentRunner _runner = new();
    private readonly IJobStore _store;
    private readonly JobQueue _queue = new();
    private readonly BridgeOptions _options;

    public JobWorkerTests()
    {
        _store = _db.CreateStore();
        _options = new BridgeOptions
        {
            Token = new string('t', 32),
            ProjectsRoot = _root,
            RolesDir = Path.Combine(AppContext.BaseDirectory, "roles"),
            TempDir = Path.Combine(_root, "_tmp"),
        };
    }

    public void Dispose()
    {
        _db.Dispose();
        try
        {
            Directory.Delete(_root, recursive: true);
        }
        catch (IOException)
        {
        }
    }

    private JobWorker CreateWorker() =>
        new(_store, new EventHub(_store), _queue, _runner, _options, NullLogger<JobWorker>.Instance);

    private async Task<Job> RunToEnd(string input = "fikir", string projectId = "deneme")
    {
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var job = await _store.CreateAsync(projectId, Stage.Research, input, Ct);
            _queue.Enqueue(job.Id);
            return await WaitForStatus(job.Id, s => s is not (JobStatus.Queued or JobStatus.Running));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    private async Task<Job> WaitForStatus(Guid id, Func<JobStatus, bool> done)
    {
        var deadline = DateTime.UtcNow.AddSeconds(10);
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

    [Fact]
    public async Task Successful_run_waits_at_gate_and_writes_result_file()
    {
        _runner.Lines = Samples.Lines("basit");

        var job = await RunToEnd();

        Assert.Equal(JobStatus.WaitingGate, job.Status);
        Assert.False(string.IsNullOrEmpty(job.Result));
        Assert.False(string.IsNullOrEmpty(job.SessionId));
        var file = Path.Combine(_root, "deneme", "cikti", $"arastirma-{job.Id}.md");
        Assert.True(File.Exists(file));
        Assert.Equal(job.Result, File.ReadAllText(file));
        var events = await _store.ReadEventsAsync(job.Id, 0, Ct);
        var last = events[^1];
        Assert.Equal(EventType.Gate, last.Type);
        Assert.Equal("kapsam", last.Text);
        Assert.Equal("kopru", last.Agent);
        Assert.Contains(events, e => e.Type == EventType.Message && e.Agent == "sef");
        Assert.Equal(Enumerable.Range(1, events.Count).Select(i => (long)i), events.Select(e => e.Seq));
    }

    [Fact]
    public async Task Exit_without_result_line_fails_without_gate()
    {
        _runner.Lines = Samples.Lines("basit").Take(3).ToArray();
        _runner.ExitCode = 1;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith("Koşu sonuç vermeden bitti (çıkış kodu 1).", job.Error);
        var events = await _store.ReadEventsAsync(job.Id, 0, Ct);
        Assert.DoesNotContain(events, e => e.Type == EventType.Gate);
        Assert.Equal(EventType.Error, events[^1].Type);
    }

    [Fact]
    public async Task Error_result_fails_with_cli_message()
    {
        _runner.Lines = Samples.Lines("giris-yok");
        _runner.ExitCode = 1;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith("Ajan hata bildirdi: Failed to authenticate", job.Error);
        Assert.Null(job.Result);
    }

    [Fact]
    public async Task Error_result_with_zero_exit_still_fails()
    {
        _runner.Lines = Samples.Lines("giris-yok");
        _runner.ExitCode = 0;

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith("Ajan hata bildirdi:", job.Error);
    }

    [Fact]
    public async Task Timeout_fails_with_timeout_message()
    {
        _runner.Lines = Samples.Lines("basit").Take(3).ToArray();
        _runner.ThrowAfterLines = new TimeoutException();

        var job = await RunToEnd();

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.StartsWith("Koşu 30 dakikayı aştı ve durduruldu.", job.Error);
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
            var first = await _store.CreateAsync("a", Stage.Research, "1", Ct);
            var second = await _store.CreateAsync("b", Stage.Research, "2", Ct);
            _queue.Enqueue(first.Id);
            _queue.Enqueue(second.Id);

            await WaitForStatus(first.Id, s => s == JobStatus.Running);
            await Task.Delay(200);
            Assert.Equal(JobStatus.Queued, (await _store.GetAsync(second.Id, Ct))!.Status);
            Assert.Equal(1, _runner.Running);

            release.SetResult();
            Assert.Equal(JobStatus.WaitingGate, (await WaitForStatus(first.Id, s => s != JobStatus.Running)).Status);
            Assert.Equal(JobStatus.WaitingGate, (await WaitForStatus(second.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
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
            var job = await _store.CreateAsync("a", Stage.Research, "1", Ct);
            _queue.Enqueue(job.Id);
            await WaitForStatus(job.Id, s => s == JobStatus.Running);

            Assert.True(_queue.TryCancel(job.Id));

            Assert.Equal(JobStatus.Cancelled, (await WaitForStatus(job.Id, s => s != JobStatus.Running)).Status);
            Assert.False(_queue.TryCancel(job.Id));
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Startup_fails_running_jobs_and_requeues_queued_jobs()
    {
        var stale = await _store.CreateAsync("a", Stage.Research, "eski", Ct);
        await _store.TryMoveAsync(stale.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);
        var waiting = await _store.CreateAsync("b", Stage.Research, "bekleyen", Ct);
        _runner.Lines = Samples.Lines("basit");

        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var failed = await WaitForStatus(stale.Id, s => s != JobStatus.Running);
            Assert.Equal(JobStatus.Failed, failed.Status);
            Assert.Equal("Köprü yeniden başladı, koşu yarıda kaldı.", failed.Error);
            Assert.Equal(JobStatus.WaitingGate, (await WaitForStatus(waiting.Id, s => s is not (JobStatus.Queued or JobStatus.Running))).Status);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Runner_receives_turkish_prompt_tools_and_system_prompt()
    {
        _runner.Lines = Samples.Lines("basit");
        const string input = "Serbest çalışanlar için ğüşıöç İİ takip";

        var job = await RunToEnd(input, "not-defteri");

        var spec = Assert.Single(_runner.Specs);
        Assert.Equal(input, spec.Prompt);
        Assert.Equal("Read,Glob,Grep,WebSearch,WebFetch", string.Join(',', spec.Tools));
        Assert.Equal("Read,Glob,Grep,WebSearch,WebFetch", string.Join(',', spec.AllowedTools));
        Assert.Empty(spec.DisallowedTools);
        Assert.Equal(Path.GetFullPath(Path.Combine(_root, "not-defteri")), spec.WorkingDirectory);
        Assert.Equal(TimeSpan.FromMinutes(30), spec.Timeout);
        Assert.Equal(JobStatus.WaitingGate, job.Status);
        Assert.False(File.Exists(spec.SystemPromptFile), "Sistem istemi dosyası koşudan sonra silinmeli.");
    }

    [Fact]
    public void System_prompt_is_rules_blank_line_researcher_without_bom()
    {
        var path = JobWorker.WriteSystemPrompt(_options, Guid.NewGuid());
        try
        {
            var bytes = File.ReadAllBytes(path);
            Assert.False(bytes.Length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF);
            var rules = File.ReadAllText(Path.Combine(_options.RolesDir, "degismez-kurallar.md"));
            var researcher = File.ReadAllText(Path.Combine(_options.RolesDir, "arastirmaci.md"));
            Assert.Equal(rules.TrimEnd() + "\n\n" + researcher, File.ReadAllText(path));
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

        var job = await RunToEnd("x", projectId);

        Assert.Equal(JobStatus.Failed, job.Status);
        Assert.Equal("Proje kimliği geçersiz.", job.Error);
        Assert.Empty(_runner.Specs);
    }
}
