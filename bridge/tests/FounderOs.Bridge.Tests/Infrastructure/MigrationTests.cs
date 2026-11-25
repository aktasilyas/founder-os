using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary>
/// Fixtures/bridge-v1.db: K1 şemasıyla (commit 9402135) üretilmiş v1 veritabanı; içeriği Fixtures/bridge-v1-data.sql.
/// Proje "eski-fikir", iki research işi (approved, failed), toplam 8 olay.
/// Fixtures/bridge-v2.db: K2 şemasıyla (commit 14b06cc'deki Schema.sql, user_version 2) üretildi; içeriği Fixtures/bridge-v2-data.sql.
/// Proje "eski-proje", bir research (done) ve bir develop (failed) işi, toplam 4 olay.
/// </summary>
public sealed class MigrationTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private static readonly Guid First = Guid.Parse("11111111-1111-4111-8111-111111111111");
    private static readonly Guid Second = Guid.Parse("22222222-2222-4222-8222-222222222222");

    private readonly TempDb _db = new();

    public void Dispose() => _db.Dispose();

    private static long Scalar(SqliteConnection conn, string sql)
    {
        using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;
        return Convert.ToInt64(cmd.ExecuteScalar());
    }

    private static List<string> Rows(SqliteConnection conn, string sql)
    {
        using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;
        using var r = cmd.ExecuteReader();
        var rows = new List<string>();
        while (r.Read())
        {
            rows.Add(string.Join("|", Enumerable.Range(0, r.FieldCount)
                .Select(i => r.IsDBNull(i) ? "<null>" : Convert.ToString(r.GetValue(i)))));
        }
        return rows;
    }

    private string Snapshot()
    {
        using var conn = _db.OpenRaw();
        return string.Join("\n",
            Rows(conn, "PRAGMA user_version")
                .Concat(Rows(conn, "SELECT type, name, sql FROM sqlite_master ORDER BY type, name"))
                .Concat(Rows(conn, "SELECT * FROM projects ORDER BY id"))
                .Concat(Rows(conn, "SELECT rowid, * FROM jobs ORDER BY rowid"))
                .Concat(Rows(conn, "SELECT rowid, * FROM events ORDER BY rowid")));
    }

    [Fact]
    public void Fixture_is_a_v1_database()
    {
        _db.CopyFixture("bridge-v1.db");
        using var conn = _db.OpenRaw();

        Assert.Equal(0, Scalar(conn, "PRAGMA user_version"));
        Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM sqlite_master WHERE name = 'projects'"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM jobs"));
        Assert.Equal(8, Scalar(conn, "SELECT count(*) FROM events"));
    }

    [Fact]
    public async Task V1_database_is_migrated_and_old_jobs_and_events_are_read()
    {
        _db.CopyFixture("bridge-v1.db");

        var store = _db.CreateStore();

        using (var conn = _db.OpenRaw())
        {
            Assert.Equal(3, Scalar(conn, "PRAGMA user_version"));
        }
        var jobs = await store.ListAsync("eski-fikir", Ct);
        Assert.Equal([Second, First], jobs.Select(j => j.Id));
        var first = jobs[1];
        Assert.Equal(Stage.Research, first.Stage);
        Assert.Equal(JobStatus.Approved, first.Status);
        Assert.Equal("Çay ocağı için sipariş defteri: ğüşıöç", first.Input);
        Assert.Equal("oturum-1", first.SessionId);
        Assert.Equal("Araştırma sonucu: pazar küçük ama sadık.", first.Result);
        Assert.Equal("iyi görünüyor", first.DecisionNote);
        Assert.Equal(DateTimeOffset.FromUnixTimeMilliseconds(1795000000000), first.CreatedAt);
        Assert.Equal(DateTimeOffset.FromUnixTimeMilliseconds(1795000060000), first.UpdatedAt);
        var second = jobs[0];
        Assert.Equal(JobStatus.Failed, second.Status);
        Assert.Equal("Köprü yeniden başladı, koşu yarıda kaldı.", second.Error);

        var firstEvents = await store.ReadEventsAsync(First, 0, Ct);
        Assert.Equal([1L, 2, 3, 4, 5], firstEvents.Select(e => e.Seq));
        Assert.Equal([1L, 2, 3, 4, 5], firstEvents.Select(e => e.GlobalId));
        Assert.Equal("Pazarı inceliyorum: çğıöşüİ", firstEvents[2].Text);
        Assert.Equal("sef", firstEvents[2].Agent);
        Assert.Equal(EventType.Gate, firstEvents[3].Type);
        Assert.Equal([6L, 7, 8], (await store.ReadEventsAsync(Second, 0, Ct)).Select(e => e.GlobalId));
        Assert.Equal(8, (await store.ReadProjectEventsAsync("eski-fikir", 0, Ct)).Count);
    }

    [Fact]
    public async Task Migration_creates_one_project_per_v1_project_id()
    {
        _db.CopyFixture("bridge-v1.db");

        var store = _db.CreateStore();

        var project = Assert.Single(await store.ListProjectsAsync(Ct));
        Assert.Equal("eski-fikir", project.Id);
        Assert.Equal("eski-fikir", project.Name);
        Assert.Equal("Çay ocağı için sipariş defteri: ğüşıöç", project.Idea);
        Assert.Equal(DateTimeOffset.FromUnixTimeMilliseconds(1795000000000), project.CreatedAt);
        Assert.Equal(project, await store.GetProjectAsync("eski-fikir", Ct));
    }

    [Fact]
    public async Task Migrated_project_can_continue_its_chain()
    {
        _db.CopyFixture("bridge-v1.db");
        var store = _db.CreateStore();

        var next = await store.CreateNextAsync(Second, Stage.Research, "yeniden", Ct);

        Assert.NotNull(next);
        Assert.Equal("eski-fikir", next!.ProjectId);
        Assert.Equal(9, (await store.ReadEventsAsync(next.Id, 0, Ct)).Single().GlobalId);
    }

    [Fact]
    public void Migrated_database_accepts_new_stage_and_status_and_keeps_checks_and_triggers()
    {
        _db.CopyFixture("bridge-v1.db");
        _db.CreateStore();
        using var conn = _db.OpenRaw();

        using (var cmd = conn.CreateCommand())
        {
            cmd.CommandText = "UPDATE jobs SET stage = 'scope', status = 'done' WHERE id = $id";
            cmd.Parameters.AddWithValue("$id", First.ToString());
            Assert.Equal(1, cmd.ExecuteNonQuery());
        }
        using (var bad = conn.CreateCommand())
        {
            bad.CommandText = "UPDATE jobs SET status = 'bitti'";
            Assert.Throws<SqliteException>(() => bad.ExecuteNonQuery());
        }
        Assert.Equal(["events_no_delete", "events_no_update"],
            Rows(conn, "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name"));
        using (var update = conn.CreateCommand())
        {
            update.CommandText = "UPDATE events SET text = 'x'";
            Assert.Throws<SqliteException>(() => update.ExecuteNonQuery());
        }
        using (var delete = conn.CreateCommand())
        {
            delete.CommandText = "DELETE FROM events";
            Assert.Throws<SqliteException>(() => delete.ExecuteNonQuery());
        }
        Assert.Empty(Rows(conn, "PRAGMA foreign_key_check"));
        Assert.Equal("projects", Rows(conn, "PRAGMA foreign_key_list(jobs)").Single().Split('|')[2]);
    }

    [Fact]
    public void Second_open_changes_nothing()
    {
        _db.CopyFixture("bridge-v1.db");
        _db.CreateStore();
        var before = Snapshot();

        _db.CreateStore();

        Assert.Equal(before, Snapshot());
    }

    [Theory]
    [InlineData("bridge-v1.db")]
    [InlineData("bridge-v2.db")]
    public void Fresh_database_is_created_at_v3_with_the_same_shape_as_a_migrated_one(string fixture)
    {
        _db.CreateStore();
        using var migrated = new TempDb();
        migrated.CopyFixture(fixture);
        migrated.CreateStore();

        using var fresh = _db.OpenRaw();
        using var old = migrated.OpenRaw();

        Assert.Equal(3, Scalar(fresh, "PRAGMA user_version"));
        Assert.Equal(3, Scalar(old, "PRAGMA user_version"));
        foreach (var sql in new[]
        {
            "PRAGMA table_info(projects)", "PRAGMA table_info(jobs)", "PRAGMA table_info(events)",
            "PRAGMA foreign_key_list(jobs)", "PRAGMA foreign_key_list(events)",
            "SELECT type, name, tbl_name FROM sqlite_master WHERE name NOT LIKE 'sqlite_%' ORDER BY type, name",
        })
        {
            Assert.Equal(Rows(fresh, sql), Rows(old, sql));
        }
        Assert.Equal("wal", Rows(fresh, "PRAGMA journal_mode").Single());
    }

    [Fact]
    public void Newer_schema_version_is_refused()
    {
        _db.CreateStore();
        using (var conn = _db.OpenRaw())
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "PRAGMA user_version = 4";
            cmd.ExecuteNonQuery();
        }

        var ex = Assert.Throws<InvalidOperationException>(() => _db.CreateStore());
        Assert.Contains("4", ex.Message);
    }

    [Fact]
    public void V2_fixture_is_a_v2_database()
    {
        _db.CopyFixture("bridge-v2.db");
        using var conn = _db.OpenRaw();

        Assert.Equal(2, Scalar(conn, "PRAGMA user_version"));
        Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM pragma_table_info('projects') WHERE name = 'archived_at'"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM jobs"));
        Assert.Equal(4, Scalar(conn, "SELECT count(*) FROM events"));
    }

    [Fact]
    public async Task V2_database_is_migrated_to_v3_and_old_jobs_and_events_are_read()
    {
        _db.CopyFixture("bridge-v2.db");

        var store = _db.CreateStore();

        using (var conn = _db.OpenRaw())
        {
            Assert.Equal(3, Scalar(conn, "PRAGMA user_version"));
        }
        var project = Assert.Single(await store.ListProjectsAsync(Ct));
        Assert.Equal(("eski-proje", "Eski proje", "Esnaf için veresiye defteri: ğüşıöç"), (project.Id, project.Name, project.Idea));
        var jobs = await store.ListAsync("eski-proje", Ct);
        Assert.Equal([Stage.Develop, Stage.Research], jobs.Select(j => j.Stage));
        Assert.Equal(JobStatus.Failed, jobs[0].Status);
        Assert.Equal("Koşu sonuç vermeden bitti (çıkış kodu 1).", jobs[0].Error);
        Assert.Equal("oturum-3", jobs[1].SessionId);
        Assert.Equal([1L, 2, 3, 4], (await store.ReadProjectEventsAsync("eski-proje", 0, Ct)).Select(e => e.GlobalId));
    }

    [Fact]
    public async Task Migrated_v2_database_accepts_verify_stage_and_archived_at()
    {
        _db.CopyFixture("bridge-v2.db");
        var store = _db.CreateStore();

        var verify = await store.CreateNextAsync(Guid.Parse("44444444-4444-4444-8444-444444444444"), Stage.Verify, "fikir", Ct);
        Assert.Equal(Stage.Verify, verify?.Stage);
        Assert.Equal(Stage.Verify, (await store.GetAsync(verify!.Id, Ct))!.Stage);

        using var conn = _db.OpenRaw();
        using (var cmd = conn.CreateCommand())
        {
            cmd.CommandText = "UPDATE projects SET archived_at = 1796000300000 WHERE id = 'eski-proje'";
            Assert.Equal(1, cmd.ExecuteNonQuery());
        }
        using (var bad = conn.CreateCommand())
        {
            bad.CommandText = "UPDATE jobs SET stage = 'dogrulama'";
            Assert.Throws<SqliteException>(() => bad.ExecuteNonQuery());
        }
        Assert.Equal(["events_no_delete", "events_no_update"],
            Rows(conn, "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name"));
        Assert.Empty(Rows(conn, "PRAGMA foreign_key_check"));
    }

    [Fact]
    public void Second_open_of_migrated_v2_changes_nothing()
    {
        _db.CopyFixture("bridge-v2.db");
        _db.CreateStore();
        var before = Snapshot();

        _db.CreateStore();

        Assert.Equal(before, Snapshot());
    }
}
