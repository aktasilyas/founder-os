using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class SqliteJobStoreTests : IDisposable
{
    private readonly TempDb _db = new();
    private static readonly CancellationToken Ct = CancellationToken.None;

    public void Dispose() => _db.Dispose();

    [Fact]
    public async Task Create_then_get_returns_same_values_and_one_event()
    {
        var store = _db.CreateStore();

        var created = await store.CreateAsync("not-defteri", Stage.Research, "fikir", Ct);
        var read = await store.GetAsync(created.Id, Ct);
        var events = await store.ReadEventsAsync(created.Id, 0, Ct);

        Assert.Equal(created, read);
        Assert.Equal(JobStatus.Queued, created.Status);
        Assert.Equal(_db.Clock.UtcNow, created.CreatedAt);
        var e = Assert.Single(events);
        Assert.Equal(1, e.Seq);
        Assert.Equal(EventType.Status, e.Type);
        Assert.Equal("Sıraya alındı", e.Text);
    }

    [Fact]
    public async Task Get_unknown_returns_null()
    {
        var store = _db.CreateStore();

        Assert.Null(await store.GetAsync(Guid.NewGuid(), Ct));
    }

    [Fact]
    public async Task Move_twice_from_same_state_only_succeeds_once()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);

        var first = await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "Koşu başlıyor", Ct);
        var second = await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "Koşu başlıyor", Ct);

        Assert.NotNull(first);
        Assert.Equal(2, first!.Seq);
        Assert.Null(second);
        Assert.Equal(2, (await store.ReadEventsAsync(job.Id, 0, Ct)).Count);
        Assert.Equal(JobStatus.Running, (await store.GetAsync(job.Id, Ct))!.Status);
    }

    [Fact]
    public async Task Move_applies_patch_and_keeps_unpatched_fields()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);
        await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(SessionId: "s1"), "kopru", EventType.Status, "başladı", Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddMinutes(5);

        await store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(Result: "sonuç"), "kopru", EventType.Gate, "kapsam", Ct);
        var read = (await store.GetAsync(job.Id, Ct))!;

        Assert.Equal("s1", read.SessionId);
        Assert.Equal("sonuç", read.Result);
        Assert.Equal(JobStatus.WaitingGate, read.Status);
        Assert.Equal(_db.Clock.UtcNow, read.UpdatedAt);
        Assert.Equal(job.CreatedAt, read.CreatedAt);
    }

    [Fact]
    public async Task Disallowed_transition_throws()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);

        await Assert.ThrowsAsync<InvalidOperationException>(() =>
            store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Approved, new JobPatch(), "kopru", EventType.Status, "x", Ct));
    }

    [Fact]
    public async Task Events_cannot_be_updated_or_deleted()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);

        using var conn = new SqliteConnection($"Data Source={_db.Path}");
        conn.Open();
        using var update = conn.CreateCommand();
        update.CommandText = "UPDATE events SET text = 'x'";
        using var delete = conn.CreateCommand();
        delete.CommandText = "DELETE FROM events";

        Assert.Throws<SqliteException>(() => update.ExecuteNonQuery());
        Assert.Throws<SqliteException>(() => delete.ExecuteNonQuery());
        Assert.Single(await store.ReadEventsAsync(job.Id, 0, Ct));
    }

    [Fact]
    public async Task Invalid_status_text_violates_check()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);

        using var conn = new SqliteConnection($"Data Source={_db.Path}");
        conn.Open();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = "UPDATE jobs SET status = 'bitti' WHERE id = $id";
        cmd.Parameters.AddWithValue("$id", job.Id.ToString());

        Assert.Throws<SqliteException>(() => cmd.ExecuteNonQuery());
    }

    [Fact]
    public async Task Turkish_text_round_trips()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "çğıöşüİ fikir", Ct);

        await store.AppendEventAsync(job.Id, "sef", EventType.Message, "Şöyle: çğıöşüİ", Ct);

        Assert.Equal("çğıöşüİ fikir", (await store.GetAsync(job.Id, Ct))!.Input);
        Assert.Equal("Şöyle: çğıöşüİ", (await store.ReadEventsAsync(job.Id, 1, Ct)).Single().Text);
    }

    [Fact]
    public async Task Read_events_after_seq_and_seq_is_per_job()
    {
        var store = _db.CreateStore();
        var a = await store.CreateAsync("a", Stage.Research, "x", Ct);
        var b = await store.CreateAsync("b", Stage.Research, "y", Ct);
        await store.AppendEventAsync(a.Id, "sef", EventType.Message, "1", Ct);
        await store.AppendEventAsync(a.Id, "sef", EventType.Message, "2", Ct);
        var bEvent = await store.AppendEventAsync(b.Id, "sef", EventType.Message, "3", Ct);

        var after = await store.ReadEventsAsync(a.Id, 1, Ct);

        Assert.Equal([2L, 3L], after.Select(e => e.Seq));
        Assert.Equal(2, bEvent.Seq);
    }

    [Fact]
    public async Task List_is_newest_first_and_filters_by_project_and_status()
    {
        var store = _db.CreateStore();
        var first = await store.CreateAsync("a", Stage.Research, "1", Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddSeconds(1);
        var second = await store.CreateAsync("b", Stage.Research, "2", Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddSeconds(1);
        var third = await store.CreateAsync("a", Stage.Research, "3", Ct);
        await store.TryMoveAsync(second.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);

        Assert.Equal([third.Id, second.Id, first.Id], (await store.ListAsync(null, Ct)).Select(j => j.Id));
        Assert.Equal([third.Id, first.Id], (await store.ListAsync("a", Ct)).Select(j => j.Id));
        Assert.Equal([second.Id], (await store.ListByStatusAsync(JobStatus.Running, Ct)).Select(j => j.Id));
        Assert.Equal([first.Id, third.Id], (await store.ListByStatusAsync(JobStatus.Queued, Ct)).Select(j => j.Id));
    }
}
