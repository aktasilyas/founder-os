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

    [Fact]
    public async Task Running_job_can_move_to_done()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);
        await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", Ct);

        var e = await store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.Done, new JobPatch(Result: "r"), "kopru", EventType.Result, "bitti", Ct);

        Assert.NotNull(e);
        Assert.Equal(JobStatus.Done, (await store.GetAsync(job.Id, Ct))!.Status);
    }

    [Fact]
    public async Task Create_project_writes_project_first_research_job_and_its_event()
    {
        var store = _db.CreateStore();

        var created = await store.CreateProjectAsync("fatura-takip", "Fatura Takip", "Faturaları çğıöşü takip et", Ct);

        Assert.NotNull(created);
        var (project, job) = created!.Value;
        Assert.Equal(new Project("fatura-takip", "Fatura Takip", "Faturaları çğıöşü takip et", _db.Clock.UtcNow), project);
        Assert.Equal(project, await store.GetProjectAsync("fatura-takip", Ct));
        Assert.Equal("fatura-takip", job.ProjectId);
        Assert.Equal(Stage.Research, job.Stage);
        Assert.Equal(JobStatus.Queued, job.Status);
        Assert.Equal("Faturaları çğıöşü takip et", job.Input);
        Assert.Equal(job, await store.GetAsync(job.Id, Ct));
        Assert.Equal("Sıraya alındı", (await store.ReadEventsAsync(job.Id, 0, Ct)).Single().Text);
    }

    [Fact]
    public async Task Create_project_twice_with_same_id_returns_null_and_keeps_one_job()
    {
        var store = _db.CreateStore();

        var first = await store.CreateProjectAsync("a", "A", "fikir", Ct);
        var second = await store.CreateProjectAsync("a", "B", "başka fikir", Ct);

        Assert.NotNull(first);
        Assert.Null(second);
        Assert.Single(await store.ListAsync("a", Ct));
        Assert.Equal("A", (await store.GetProjectAsync("a", Ct))!.Name);
    }

    [Fact]
    public async Task Projects_are_listed_newest_first_and_unknown_is_null()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "1", Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddSeconds(1);
        await store.CreateProjectAsync("b", "B", "2", Ct);

        Assert.Equal(["b", "a"], (await store.ListProjectsAsync(Ct)).Select(p => p.Id));
        Assert.Null(await store.GetProjectAsync("yok", Ct));
    }

    private static async Task Finish(IJobStore store, Job job)
    {
        Assert.NotNull(await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct));
        Assert.NotNull(await store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.Failed, new JobPatch(Error: "e"), "kopru", EventType.Error, "e", Ct));
    }

    [Fact]
    public async Task Archived_project_leaves_the_list_but_is_still_read_with_its_jobs_and_events()
    {
        var store = _db.CreateStore();
        var a = (await store.CreateProjectAsync("a", "A", "1", Ct))!.Value.FirstJob;
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddSeconds(1);
        await store.CreateProjectAsync("b", "B", "2", Ct);
        await Finish(store, a);
        var eventsBefore = await store.ReadProjectEventsAsync("a", 0, Ct);
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddSeconds(1);
        var archivedAt = _db.Clock.UtcNow;

        Assert.True(await store.ArchiveProjectAsync("a", Ct));

        Assert.Equal(["b"], (await store.ListProjectsAsync(Ct)).Select(p => p.Id));
        var archived = Assert.Single(await store.ListArchivedProjectsAsync(Ct));
        Assert.Equal(("a", archivedAt), (archived.Id, archived.ArchivedAt));
        Assert.Equal(archivedAt, (await store.GetProjectAsync("a", Ct))!.ArchivedAt);
        Assert.Null((await store.GetProjectAsync("b", Ct))!.ArchivedAt);
        Assert.Single(await store.ListAsync("a", Ct));
        Assert.Equal(eventsBefore, await store.ReadProjectEventsAsync("a", 0, Ct));
    }

    [Fact]
    public async Task Archiving_twice_keeps_the_first_time()
    {
        var store = _db.CreateStore();
        await Finish(store, (await store.CreateProjectAsync("a", "A", "1", Ct))!.Value.FirstJob);
        var first = _db.Clock.UtcNow;
        Assert.True(await store.ArchiveProjectAsync("a", Ct));
        _db.Clock.UtcNow = first.AddMinutes(1);

        Assert.True(await store.ArchiveProjectAsync("a", Ct));

        Assert.Equal(first, (await store.GetProjectAsync("a", Ct))!.ArchivedAt);
    }

    [Fact]
    public async Task Project_with_queued_or_running_job_or_unknown_project_is_not_archived()
    {
        var store = _db.CreateStore();
        var job = (await store.CreateProjectAsync("a", "A", "1", Ct))!.Value.FirstJob;

        Assert.False(await store.ArchiveProjectAsync("a", Ct));
        await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);
        Assert.False(await store.ArchiveProjectAsync("a", Ct));
        Assert.False(await store.ArchiveProjectAsync("yok", Ct));

        Assert.Null((await store.GetProjectAsync("a", Ct))!.ArchivedAt);
        Assert.Single(await store.ListProjectsAsync(Ct));
    }

    [Fact]
    public async Task Archived_project_gets_no_next_job()
    {
        var store = _db.CreateStore();
        var job = (await store.CreateProjectAsync("a", "A", "1", Ct))!.Value.FirstJob;
        await Finish(store, job);
        Assert.True(await store.ArchiveProjectAsync("a", Ct));

        Assert.Null(await store.CreateNextAsync(job.Id, Stage.Research, "1", Ct));
        Assert.Single(await store.ListAsync("a", Ct));
    }

    [Fact]
    public async Task Legacy_create_adds_a_project_row_once_and_keeps_an_existing_one()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("var", "Var Olan", "ilk fikir", Ct);

        await store.CreateAsync("yeni", Stage.Research, "eski yoldan fikir", Ct);
        await store.CreateAsync("yeni", Stage.Research, "ikinci", Ct);
        await store.CreateAsync("var", Stage.Research, "ek iş", Ct);

        Assert.Equal(new Project("yeni", "yeni", "eski yoldan fikir", _db.Clock.UtcNow), await store.GetProjectAsync("yeni", Ct));
        Assert.Equal("Var Olan", (await store.GetProjectAsync("var", Ct))!.Name);
        Assert.Equal(2, (await store.ListProjectsAsync(Ct)).Count);
    }

    [Fact]
    public async Task Create_next_twice_with_same_after_creates_one_job()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;

        var next = await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct);
        var again = await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct);

        Assert.NotNull(next);
        Assert.Null(again);
        Assert.Equal(Stage.Scope, next!.Stage);
        Assert.Equal(JobStatus.Queued, next.Status);
        Assert.Equal("a", next.ProjectId);
        Assert.Equal("Sıraya alındı", (await store.ReadEventsAsync(next.Id, 0, Ct)).Single().Text);
        Assert.Equal([next.Id, first.Id], (await store.ListAsync("a", Ct)).Select(j => j.Id));
    }

    [Fact]
    public async Task Create_next_in_parallel_creates_exactly_one_job()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;

        var results = await Task.WhenAll(Enumerable.Range(0, 8)
            .Select(_ => Task.Run(() => store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct))));

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await store.ListAsync("a", Ct)).Count);
    }

    [Fact]
    public async Task Create_next_after_a_job_that_is_not_the_latest_returns_null()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct);

        Assert.Null(await store.CreateNextAsync(first.Id, Stage.Develop, "fikir", Ct));
        Assert.Null(await store.CreateNextAsync(Guid.NewGuid(), Stage.Scope, "fikir", Ct));
        Assert.Equal(2, (await store.ListAsync("a", Ct)).Count);
    }

    [Fact]
    public async Task Create_next_is_latest_even_if_clock_went_back()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddMinutes(-5);

        var next = await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct);

        Assert.Equal(next!.Id, (await store.ListAsync("a", Ct))[0].Id);
        Assert.Null(await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct));
        Assert.NotNull(await store.CreateNextAsync(next.Id, Stage.Develop, "fikir", Ct));
    }

    [Fact]
    public async Task Global_id_is_returned_from_append_and_move_and_matches_reads()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Research, "x", Ct);

        var moved = await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", Ct);
        var appended = await store.AppendEventAsync(job.Id, "arastirmaci", EventType.Message, "m", Ct);

        var read = await store.ReadEventsAsync(job.Id, 0, Ct);
        Assert.Equal([1L, 2, 3], read.Select(e => e.GlobalId));
        Assert.Equal(read[1], moved);
        Assert.Equal(read[2], appended);
    }

    [Fact]
    public async Task Project_events_span_jobs_in_global_order_and_resume_after_global_id()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        var (_, other) = (await store.CreateProjectAsync("b", "B", "başka", Ct))!.Value;
        var second = (await store.CreateNextAsync(first.Id, Stage.Scope, "fikir", Ct))!;
        await store.AppendEventAsync(other.Id, "arastirmaci", EventType.Message, "b", Ct);
        var last = await store.AppendEventAsync(first.Id, "arastirmaci", EventType.Message, "geç", Ct);

        var all = await store.ReadProjectEventsAsync("a", 0, Ct);
        var after = await store.ReadProjectEventsAsync("a", all[0].GlobalId, Ct);

        Assert.Equal([first.Id, second.Id, first.Id], all.Select(e => e.JobId));
        Assert.Equal(all.Select(e => e.GlobalId).Order(), all.Select(e => e.GlobalId));
        Assert.Equal(last, all[2]);
        Assert.Equal(all.Skip(1), after);
        Assert.Empty(await store.ReadProjectEventsAsync("a", last.GlobalId, Ct));
        Assert.Empty(await store.ReadProjectEventsAsync("yok", 0, Ct));
    }

    [Fact]
    public async Task Last_activity_is_latest_non_message_event_with_stage_and_null_for_unknown_project()
    {
        var store = _db.CreateStore();
        Assert.Null(await store.LastActivityAsync("yok", Ct));
        var research = (await store.CreateProjectAsync("not-defteri", "Not Defteri", "fikir", Ct))!.Value.FirstJob;
        await store.TryMoveAsync(research.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "Koşu başlıyor", Ct);
        _db.Clock.UtcNow += TimeSpan.FromSeconds(5);
        await store.AppendEventAsync(research.Id, "arastirmaci", EventType.Tool, "WebSearch", Ct);
        var toolTime = _db.Clock.UtcNow;
        _db.Clock.UtcNow += TimeSpan.FromSeconds(5);
        await store.AppendEventAsync(research.Id, "arastirmaci", EventType.Message, "Düşünüyorum", Ct);

        var activity = await store.LastActivityAsync("not-defteri", Ct);

        Assert.NotNull(activity);
        Assert.Equal("arastirmaci", activity.Agent);
        Assert.Equal(EventType.Tool, activity.Type);
        Assert.Equal("WebSearch", activity.Text);
        Assert.Equal(Stage.Research, activity.Stage);
        Assert.Equal(toolTime, activity.Ts);
    }
}
