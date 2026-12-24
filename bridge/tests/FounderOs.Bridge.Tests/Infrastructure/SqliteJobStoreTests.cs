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
    public async Task Source_idea_id_is_kept_in_the_project_and_in_each_read_path()
    {
        const string sourceIdeaId = "Radar_2026-a";
        var store = _db.CreateStore();
        var (project, job) = (await store.CreateProjectAsync("a", "A", "fikir", Ct, sourceIdeaId: sourceIdeaId))!.Value;

        Assert.Equal(sourceIdeaId, project.SourceIdeaId);
        Assert.Equal(project, await store.GetProjectAsync("a", Ct));
        Assert.Equal(project, Assert.Single(await store.ListProjectsAsync(Ct)));

        await Finish(store, job);
        Assert.True(await store.ArchiveProjectAsync("a", Ct));

        Assert.Empty(await store.ListProjectsAsync(Ct));
        var archived = Assert.Single(await store.ListArchivedProjectsAsync(Ct));
        Assert.Equal(sourceIdeaId, archived.SourceIdeaId);
        Assert.Equal(archived, await store.GetProjectAsync("a", Ct));
    }

    [Fact]
    public async Task Create_project_without_source_idea_id_stores_null()
    {
        var store = _db.CreateStore();
        var (project, _) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;

        Assert.Null(project.SourceIdeaId);
        using var conn = _db.OpenRaw();
        using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT source_idea_id FROM projects WHERE id = 'a'";
        Assert.Equal(DBNull.Value, cmd.ExecuteScalar());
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

        Assert.Null(await store.CreateNextAsync(job.Id, new NextJob(Stage.Research, "1"), Ct));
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

        var next = await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct);
        var again = await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct);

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
            .Select(_ => Task.Run(() => store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct))));

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await store.ListAsync("a", Ct)).Count);
    }

    [Fact]
    public async Task Create_next_after_a_job_that_is_not_the_latest_returns_null()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct);

        Assert.Null(await store.CreateNextAsync(first.Id, new NextJob(Stage.Develop, "fikir"), Ct));
        Assert.Null(await store.CreateNextAsync(Guid.NewGuid(), new NextJob(Stage.Scope, "fikir"), Ct));
        Assert.Equal(2, (await store.ListAsync("a", Ct)).Count);
    }

    [Fact]
    public async Task Create_next_is_latest_even_if_clock_went_back()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        _db.Clock.UtcNow = _db.Clock.UtcNow.AddMinutes(-5);

        var next = await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct);

        Assert.Equal(next!.Id, (await store.ListAsync("a", Ct))[0].Id);
        Assert.Null(await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct));
        Assert.NotNull(await store.CreateNextAsync(next.Id, new NextJob(Stage.Develop, "fikir"), Ct));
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
        var second = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct))!;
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

    [Fact]
    public async Task Create_next_writes_and_reads_the_new_job_fields()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;

        var next = await store.CreateNextAsync(first.Id,
            new NextJob(Stage.Develop, "girdi", FeatureSeq: 3, Reason: JobReason.ReviewFix, Note: "Önce testleri düzelt", Branch: "ozellik/03-not-silme", Model: "opus"), Ct);

        Assert.Equal(3, next!.FeatureSeq);
        Assert.Equal(JobReason.ReviewFix, next.Reason);
        Assert.Equal("Önce testleri düzelt", next.Note);
        Assert.Equal("ozellik/03-not-silme", next.Branch);
        Assert.Equal("opus", next.Model);
        Assert.Null(next.Usage);
        Assert.Null(next.Quality);
        Assert.Equal(next, await store.GetAsync(next.Id, Ct));
        Assert.Equal(next, (await store.ListByStatusAsync(JobStatus.Queued, Ct)).Single(j => j.Id == next.Id));
    }

    [Fact]
    public async Task Create_next_defaults_new_fields_for_plain_next_job()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;

        var next = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "fikir"), Ct))!;

        Assert.Null(next.FeatureSeq);
        Assert.Equal(JobReason.Initial, next.Reason);
        Assert.Null(next.Note);
        Assert.Null(next.Branch);
        Assert.Null(next.Model);
    }

    [Fact]
    public async Task Usage_and_quality_round_trip_through_a_move_with_turkish_issues()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Review, "x", Ct);
        var usage = new RunUsage("opus", 1200, 340, 5000, 80, 0.4271m, 91234, 7);
        var quality = new QualityVerdict(false, ["Çok büyük fark: ğüşıöç", "Test eksik"], true);

        await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", Ct);
        await store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.Done, new JobPatch(Usage: usage, Quality: quality), "kopru", EventType.Result, "bitti", Ct);

        var read = (await store.GetAsync(job.Id, Ct))!;
        Assert.Equal(usage, read.Usage);
        Assert.Equal(quality.Passed, read.Quality!.Passed);
        Assert.Equal(quality.Fixable, read.Quality.Fixable);
        Assert.Equal(quality.Issues, read.Quality.Issues);
    }

    [Fact]
    public async Task Move_without_usage_keeps_the_stored_usage_and_waiting_gate_can_become_revised()
    {
        var store = _db.CreateStore();
        var job = await store.CreateAsync("a", Stage.Plan, "x", Ct);
        var usage = new RunUsage(null, 1, 2, 3, 4, 0m, 5, 1);
        await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(Usage: usage), "kopru", EventType.Status, "a", Ct);
        await store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(), "mimar", EventType.Gate, "b", Ct);

        var moved = await store.TryMoveAsync(job.Id, JobStatus.WaitingGate, JobStatus.Revised, new JobPatch(DecisionNote: "Üçüncü maddeyi çıkar"), "kullanici", EventType.Status, "Düzeltme istendi", Ct);

        Assert.NotNull(moved);
        var read = (await store.GetAsync(job.Id, Ct))!;
        Assert.Equal(JobStatus.Revised, read.Status);
        Assert.Equal(usage, read.Usage);
        Assert.Null(read.Usage!.Model);
    }

    [Fact]
    public async Task Roadmap_is_empty_for_a_new_project()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "fikir", Ct);

        Assert.Empty(await store.ListFeaturesAsync("a", Ct));
        Assert.Empty(await store.ListFeaturesAsync("yok", Ct));
    }

    [Fact]
    public async Task Replace_roadmap_twice_keeps_only_the_second_list()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "fikir", Ct);

        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1"), ("İkinci", "b2"), ("Üçüncü", "b3")], Ct);
        await store.ReplaceRoadmapAsync("a", [("Yeni ilk", "y1"), ("Yeni iki", "y2")], Ct);

        var list = await store.ListFeaturesAsync("a", Ct);
        Assert.Equal([1, 2], list.Select(f => f.Seq));
        Assert.Equal(["Yeni ilk", "Yeni iki"], list.Select(f => f.Title));
        Assert.Equal(["y1", "y2"], list.Select(f => f.Summary));
        Assert.All(list, f =>
        {
            Assert.Equal(FeatureKind.Feature, f.Kind);
            Assert.Equal("a", f.ProjectId);
            Assert.Null(f.RefSeq);
            Assert.Null(f.DroppedAt);
            Assert.Equal(_db.Clock.UtcNow, f.CreatedAt);
        });
    }

    [Fact]
    public async Task Replace_roadmap_only_touches_its_own_project()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "fikir", Ct);
        await store.CreateProjectAsync("b", "B", "fikir", Ct);
        await store.ReplaceRoadmapAsync("b", [("B maddesi", "s")], Ct);

        await store.ReplaceRoadmapAsync("a", [("A maddesi", "s")], Ct);

        Assert.Equal(["B maddesi"], (await store.ListFeaturesAsync("b", Ct)).Select(f => f.Title));
    }

    [Fact]
    public async Task Replace_roadmap_throws_and_changes_nothing_when_a_job_carries_a_feature_seq()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1"), ("İkinci", "b2")], Ct);
        await store.CreateNextAsync(first.Id, new NextJob(Stage.Spec, "x", FeatureSeq: 1), Ct);

        await Assert.ThrowsAsync<InvalidOperationException>(() => store.ReplaceRoadmapAsync("a", [("Yeni", "y")], Ct));

        Assert.Equal(["Birinci", "İkinci"], (await store.ListFeaturesAsync("a", Ct)).Select(f => f.Title));
    }

    [Fact]
    public async Task Add_feature_takes_the_next_seq_and_keeps_kind_and_ref()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "fikir", Ct);
        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1"), ("İkinci", "b2")], Ct);

        var fix = await store.AddFeatureAsync("a", FeatureKind.Fix, "Çökme düzelt", "Kaydederken çöküyor", 2, Ct);
        var request = await store.AddFeatureAsync("a", FeatureKind.Request, "Koyu tema", "İstek", null, Ct);

        Assert.Equal(3, fix.Seq);
        Assert.Equal(4, request.Seq);
        Assert.Equal((FeatureKind.Fix, 2), (fix.Kind, fix.RefSeq));
        Assert.Equal([1, 2, 3, 4], (await store.ListFeaturesAsync("a", Ct)).Select(f => f.Seq));
        Assert.Equal(fix, (await store.ListFeaturesAsync("a", Ct))[2]);
    }

    [Fact]
    public async Task Add_feature_to_an_empty_roadmap_starts_at_one_and_dropped_seqs_are_not_reused()
    {
        var store = _db.CreateStore();
        await store.CreateProjectAsync("a", "A", "fikir", Ct);

        var first = await store.AddFeatureAsync("a", FeatureKind.Request, "İlk", "s", null, Ct);
        await store.DropFeatureAsync("a", 1, Ct);
        var second = await store.AddFeatureAsync("a", FeatureKind.Request, "İkinci", "s", null, Ct);

        Assert.Equal(1, first.Seq);
        Assert.Equal(2, second.Seq);
    }

    [Fact]
    public async Task Create_next_for_a_dropped_item_creates_nothing()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1")], Ct);
        Assert.True(await store.DropFeatureAsync("a", 1, Ct));

        var job = await store.CreateNextAsync(first.Id, new NextJob(Stage.Spec, "x", FeatureSeq: 1), Ct);

        Assert.Null(job);
        Assert.Single(await store.ListAsync("a", Ct));
    }

    [Fact]
    public async Task Drop_feature_succeeds_once_for_a_pending_item_and_fails_when_it_has_a_job()
    {
        var store = _db.CreateStore();
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1"), ("İkinci", "b2")], Ct);
        await store.CreateNextAsync(first.Id, new NextJob(Stage.Spec, "x", FeatureSeq: 1), Ct);

        Assert.True(await store.DropFeatureAsync("a", 2, Ct));
        Assert.False(await store.DropFeatureAsync("a", 2, Ct));
        Assert.False(await store.DropFeatureAsync("a", 1, Ct));
        Assert.False(await store.DropFeatureAsync("a", 9, Ct));
        Assert.False(await store.DropFeatureAsync("yok", 1, Ct));

        var list = await store.ListFeaturesAsync("a", Ct);
        Assert.Null(list[0].DroppedAt);
        Assert.Equal(_db.Clock.UtcNow, list[1].DroppedAt);
    }

    /// <summary>İki maddeli proje; birinci maddenin geliştirme işi <paramref name="status"/> durumuna getirilir.</summary>
    private static async Task<Job> StartedItem(IJobStore store, JobStatus status)
    {
        var (_, first) = (await store.CreateProjectAsync("a", "A", "fikir", Ct))!.Value;
        Assert.NotNull(await store.TryMoveAsync(first.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct));
        Assert.NotNull(await store.TryMoveAsync(first.Id, JobStatus.Running, JobStatus.Done, new JobPatch(), "kopru", EventType.Status, "x", Ct));
        await store.ReplaceRoadmapAsync("a", [("Birinci", "b1"), ("İkinci", "b2")], Ct);
        var job = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Develop, "x", FeatureSeq: 1), Ct))!;
        if (status != JobStatus.Queued)
        {
            Assert.NotNull(await store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct));
        }
        if (status is not (JobStatus.Queued or JobStatus.Running))
        {
            Assert.NotNull(await store.TryMoveAsync(job.Id, JobStatus.Running, status, new JobPatch(), "kopru", EventType.Status, "x", Ct));
        }
        return job;
    }

    [Theory]
    [InlineData(JobStatus.Failed)]
    [InlineData(JobStatus.Cancelled)]
    public async Task Drop_feature_takes_the_item_whose_failed_or_cancelled_job_is_the_latest(JobStatus status)
    {
        var store = _db.CreateStore();
        var stuck = await StartedItem(store, status);

        Assert.True(await store.DropFeatureAsync("a", 1, Ct));
        Assert.False(await store.DropFeatureAsync("a", 1, Ct));

        Assert.Equal(_db.Clock.UtcNow, (await store.ListFeaturesAsync("a", Ct))[0].DroppedAt);
        Assert.Null(await store.CreateNextAsync(stuck.Id, new NextJob(Stage.Develop, "x", FeatureSeq: 1), Ct));
        Assert.NotNull(await store.CreateNextAsync(stuck.Id, new NextJob(Stage.Spec, "x", FeatureSeq: 2), Ct));
    }

    [Theory]
    [InlineData(JobStatus.Queued)]
    [InlineData(JobStatus.Running)]
    [InlineData(JobStatus.WaitingGate)]
    [InlineData(JobStatus.Done)]
    public async Task Drop_feature_refuses_a_started_item_that_is_not_stuck(JobStatus status)
    {
        var store = _db.CreateStore();
        await StartedItem(store, status);

        Assert.False(await store.DropFeatureAsync("a", 1, Ct));

        Assert.Null((await store.ListFeaturesAsync("a", Ct))[0].DroppedAt);
    }

    [Fact]
    public async Task Drop_feature_refuses_a_failed_item_when_a_newer_job_exists()
    {
        var store = _db.CreateStore();
        var stuck = await StartedItem(store, JobStatus.Failed);
        Assert.NotNull(await store.CreateNextAsync(stuck.Id, new NextJob(Stage.Develop, "x", FeatureSeq: 1), Ct));

        Assert.False(await store.DropFeatureAsync("a", 1, Ct));
    }

    [Fact]
    public async Task Drop_feature_refuses_a_stuck_item_of_an_archived_project_but_still_takes_a_pending_one()
    {
        var store = _db.CreateStore();
        await StartedItem(store, JobStatus.Failed);
        Assert.True(await store.ArchiveProjectAsync("a", Ct));

        Assert.False(await store.DropFeatureAsync("a", 1, Ct));
        Assert.True(await store.DropFeatureAsync("a", 2, Ct));
    }
}
