using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary><see cref="IJobStore.CountMovedToAsync"/>: özet penceresinin sınırları.</summary>
public sealed class SqliteJobStoreDigestTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;

    private readonly TempDb _db = new();
    private readonly SqliteJobStore _store;
    private readonly DateTimeOffset _now;

    public SqliteJobStoreDigestTests()
    {
        _store = _db.CreateStore();
        _now = _db.Clock.UtcNow;
    }

    public void Dispose() => _db.Dispose();

    /// <summary>İşi açar ve <paramref name="at"/> anında Running → <paramref name="to"/> taşır.</summary>
    private async Task MoveAt(DateTimeOffset at, JobStatus to)
    {
        _db.Clock.UtcNow = at;
        var job = await _store.CreateAsync("p", Stage.Research, "x", Ct);
        await _store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", Ct);
        await _store.TryMoveAsync(job.Id, JobStatus.Running, to, new JobPatch(), "kopru", EventType.Status, "son", Ct);
    }

    private Task<int> Count(JobStatus status)
    {
        var (since, until) = DigestBuilder.WindowEndingAt(_now);
        return _store.CountMovedToAsync(status, since, until, Ct);
    }

    [Fact]
    public async Task Transition_before_the_window_is_not_counted()
    {
        await MoveAt(_now.AddHours(-25), JobStatus.Done);
        await MoveAt(_now.AddHours(-24).AddMilliseconds(-1), JobStatus.Done);

        Assert.Equal(0, await Count(JobStatus.Done));
    }

    [Fact]
    public async Task Window_start_is_exclusive_and_end_inclusive()
    {
        await MoveAt(_now.AddHours(-24), JobStatus.Done);
        await MoveAt(_now.AddHours(-24).AddMilliseconds(1), JobStatus.Done);
        await MoveAt(_now, JobStatus.Done);
        await MoveAt(_now.AddMilliseconds(1), JobStatus.Done);

        Assert.Equal(2, await Count(JobStatus.Done));
    }

    [Fact]
    public async Task Counts_only_the_requested_status()
    {
        await MoveAt(_now.AddHours(-1), JobStatus.Done);
        await MoveAt(_now.AddHours(-2), JobStatus.Failed);
        await MoveAt(_now.AddHours(-3), JobStatus.Failed);
        await MoveAt(_now.AddHours(-4), JobStatus.Cancelled);

        Assert.Equal(1, await Count(JobStatus.Done));
        Assert.Equal(2, await Count(JobStatus.Failed));
    }

    [Fact]
    public async Task Job_created_before_but_finished_inside_the_window_is_counted()
    {
        _db.Clock.UtcNow = _now.AddDays(-3);
        var job = await _store.CreateAsync("p", Stage.Research, "x", Ct);
        await _store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", Ct);
        _db.Clock.UtcNow = _now.AddHours(-1);
        await _store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.Failed, new JobPatch(), "kopru", EventType.Error, "düştü", Ct);

        Assert.Equal(1, await Count(JobStatus.Failed));
    }

    [Theory]
    [InlineData(JobStatus.Queued)]
    [InlineData(JobStatus.Running)]
    [InlineData(JobStatus.WaitingGate)]
    public async Task Non_terminal_status_is_rejected(JobStatus status)
    {
        await Assert.ThrowsAsync<ArgumentException>(() => Count(status));
    }
}
