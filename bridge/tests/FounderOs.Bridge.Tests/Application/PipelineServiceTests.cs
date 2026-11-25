using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class PipelineServiceTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly TempDb _db = new();
    private readonly IJobStore _store;
    private readonly JobQueue _queue = new();
    private readonly PipelineService _pipeline;

    public PipelineServiceTests()
    {
        _store = _db.CreateStore();
        _pipeline = new PipelineService(_store, _queue);
    }

    public void Dispose() => _db.Dispose();

    private async Task<Job> Finish(Job job, JobStatus status)
    {
        await _store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);
        if (status is JobStatus.Approved or JobStatus.Rejected)
        {
            await _store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(), "kopru", EventType.Gate, "g", Ct);
            await _store.TryMoveAsync(job.Id, JobStatus.WaitingGate, status, new JobPatch(), "kullanici", EventType.Status, "k", Ct);
        }
        else if (status != JobStatus.Running)
        {
            await _store.TryMoveAsync(job.Id, JobStatus.Running, status, new JobPatch(), "kopru", EventType.Status, "y", Ct);
        }
        return (await _store.GetAsync(job.Id, Ct))!;
    }

    private async Task<Job> NewProject(string id = "fatura-takip", string idea = "Serbest çalışanlar için fatura takibi")
    {
        var created = await _store.CreateProjectAsync(id, "Fatura Takip", idea, Ct);
        return created!.Value.FirstJob;
    }

    private async Task<Guid> Dequeue()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(2));
        return await _queue.DequeueAsync(cts.Token);
    }

    [Fact]
    public async Task Research_done_creates_scope_with_project_idea_and_enqueues_it()
    {
        var research = await Finish(await NewProject(), JobStatus.Done);

        var next = await _pipeline.AdvanceAsync("fatura-takip", Ct);

        Assert.NotNull(next);
        Assert.Equal(Stage.Scope, next.Stage);
        Assert.Equal(JobStatus.Queued, next.Status);
        Assert.Equal("Serbest çalışanlar için fatura takibi", next.Input);
        Assert.Equal(next.Id, await Dequeue());
        Assert.Equal([next.Id, research.Id], (await _store.ListAsync("fatura-takip", Ct)).Select(j => j.Id));
    }

    [Fact]
    public async Task Advance_three_times_creates_one_job()
    {
        await Finish(await NewProject(), JobStatus.Done);

        var results = new[]
        {
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
        };

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    [Fact]
    public async Task Parallel_advances_create_one_job()
    {
        await Finish(await NewProject(), JobStatus.Done);

        var results = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => Task.Run(() => _pipeline.AdvanceAsync("fatura-takip", Ct))));

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    [Theory]
    [InlineData(Stage.Scope, JobStatus.Approved, Stage.Develop)]
    [InlineData(Stage.Develop, JobStatus.Done, Stage.Verify)]
    [InlineData(Stage.Verify, JobStatus.Done, Stage.Review)]
    [InlineData(Stage.Review, JobStatus.Approved, Stage.Merge)]
    public async Task Chain_follows_pipeline(Stage stage, JobStatus status, Stage expected)
    {
        var first = await Finish(await NewProject(), JobStatus.Done);
        var job = (await _store.CreateNextAsync(first.Id, new NextJob(stage, "fikir"), Ct))!;
        await Finish(job, status);

        var next = await _pipeline.AdvanceAsync("fatura-takip", Ct);

        Assert.Equal(expected, next?.Stage);
    }

    [Theory]
    [InlineData(Stage.Scope, JobStatus.Rejected)]
    [InlineData(Stage.Scope, JobStatus.Running)]
    [InlineData(Stage.Develop, JobStatus.Failed)]
    [InlineData(Stage.Develop, JobStatus.Cancelled)]
    [InlineData(Stage.Merge, JobStatus.Done)]
    public async Task Stops_where_pipeline_has_no_next(Stage stage, JobStatus status)
    {
        var first = await Finish(await NewProject(), JobStatus.Done);
        var job = (await _store.CreateNextAsync(first.Id, new NextJob(stage, "fikir"), Ct))!;
        await Finish(job, status);

        Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    [Fact]
    public async Task Unknown_or_empty_project_returns_null()
    {
        Assert.Null(await _pipeline.AdvanceAsync("yok", Ct));
        await NewProject();
        Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));
    }
}
