using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary>
/// Fixtures/bridge-v1.db: K1 şemasıyla (commit 9402135) üretilmiş v1 veritabanı; içeriği Fixtures/bridge-v1-data.sql.
/// Proje "eski-fikir", iki research işi (approved, failed), toplam 8 olay.
/// Fixtures/bridge-v2.db: K2 şemasıyla (commit 14b06cc'deki Schema.sql, user_version 2) üretildi; içeriği Fixtures/bridge-v2-data.sql.
/// Proje "eski-proje", bir research (done) ve bir develop (failed) işi, toplam 4 olay.
/// Fixtures/bridge-v3.db: K4 şemasıyla (Schema.sql, user_version 3) üretildi; içeriği Fixtures/bridge-v3-data.sql.
/// "kafe-defteri" (review/waitingGate'te) ve "bakkal-takip" (research done) projeleri, 6 iş, 13 olay.
/// Fixtures/bridge-v4.db: F1-1 öncesi şemayla (main b3f33a7'deki Schema.sql, user_version 4) üretildi; içeriği Fixtures/bridge-v4-data.sql.
/// "kafe-defteri" (develop koşuyor, yol haritasında iki madde, biri çıkarılmış) ve arşivli "eski-proje"; 2 iş, 3 olay.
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
            Assert.Equal(6, Scalar(conn, "PRAGMA user_version"));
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

        var next = await store.CreateNextAsync(Second, new NextJob(Stage.Research, "yeniden"), Ct);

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
    [InlineData("bridge-v3.db")]
    [InlineData("bridge-v4.db")]
    public void Fresh_database_is_created_at_v6_with_the_same_shape_as_a_migrated_one(string fixture)
    {
        _db.CreateStore();
        using var migrated = new TempDb();
        migrated.CopyFixture(fixture);
        migrated.CreateStore();

        using var fresh = _db.OpenRaw();
        using var old = migrated.OpenRaw();

        Assert.Equal(6, Scalar(fresh, "PRAGMA user_version"));
        Assert.Equal(6, Scalar(old, "PRAGMA user_version"));
        Assert.Equal("source_idea_id|TEXT|0", Assert.Single(Rows(fresh,
            "SELECT name, type, [notnull] FROM pragma_table_info('projects') WHERE name = 'source_idea_id'")));
        foreach (var sql in new[]
        {
            "PRAGMA table_info(projects)", "PRAGMA table_info(jobs)", "PRAGMA table_info(events)", "PRAGMA table_info(features)",
            "PRAGMA table_info(goals)", "PRAGMA index_info(goals_active)",
            "PRAGMA foreign_key_list(jobs)", "PRAGMA foreign_key_list(events)", "PRAGMA foreign_key_list(features)",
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
            cmd.CommandText = "PRAGMA user_version = 7";
            cmd.ExecuteNonQuery();
        }

        var ex = Assert.Throws<InvalidOperationException>(() => _db.CreateStore());
        Assert.Contains("7", ex.Message);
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
    public async Task V2_database_is_migrated_to_v6_and_old_jobs_and_events_are_read()
    {
        _db.CopyFixture("bridge-v2.db");

        var store = _db.CreateStore();

        using (var conn = _db.OpenRaw())
        {
            Assert.Equal(6, Scalar(conn, "PRAGMA user_version"));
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

        var verify = await store.CreateNextAsync(Guid.Parse("44444444-4444-4444-8444-444444444444"), new NextJob(Stage.Verify, "fikir"), Ct);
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
    public void V3_fixture_is_a_v3_database()
    {
        _db.CopyFixture("bridge-v3.db");
        using var conn = _db.OpenRaw();

        Assert.Equal(3, Scalar(conn, "PRAGMA user_version"));
        Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM sqlite_master WHERE name = 'features'"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM projects"));
        Assert.Equal(6, Scalar(conn, "SELECT count(*) FROM jobs"));
        Assert.Equal(13, Scalar(conn, "SELECT count(*) FROM events"));
        Assert.Equal(1, Scalar(conn, "SELECT count(*) FROM jobs WHERE stage = 'review' AND status = 'waitingGate'"));
    }

    [Fact]
    public async Task V3_database_is_migrated_to_v6_and_jobs_and_events_are_kept()
    {
        _db.CopyFixture("bridge-v3.db");
        const string jobsSql = "SELECT rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at FROM jobs ORDER BY rowid";
        List<string> jobsBefore, eventsBefore;
        using (var before = _db.OpenRaw())
        {
            jobsBefore = Rows(before, jobsSql);
            eventsBefore = Rows(before, "SELECT rowid, * FROM events ORDER BY rowid");
        }

        var store = _db.CreateStore();

        using var conn = _db.OpenRaw();
        Assert.Equal(6, Scalar(conn, "PRAGMA user_version"));
        Assert.Equal(jobsBefore, Rows(conn, jobsSql));
        Assert.Equal(eventsBefore, Rows(conn, "SELECT rowid, * FROM events ORDER BY rowid"));
        Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM features"));
        Assert.Equal(["events_no_delete", "events_no_update"],
            Rows(conn, "SELECT name FROM sqlite_master WHERE type = 'trigger' ORDER BY name"));
        Assert.Empty(Rows(conn, "PRAGMA foreign_key_check"));
        Assert.Equal(2, (await store.ListProjectsAsync(Ct)).Count);
        Assert.Equal(11, (await store.ReadProjectEventsAsync("kafe-defteri", 0, Ct)).Count);
        Assert.Equal(2, (await store.ReadProjectEventsAsync("bakkal-takip", 0, Ct)).Count);
    }

    [Fact]
    public async Task V3_migration_backfills_branch_for_develop_jobs_and_defaults_the_new_columns()
    {
        _db.CopyFixture("bridge-v3.db");

        var store = _db.CreateStore();

        var jobs = await store.ListAsync("kafe-defteri", Ct);
        var develop = Assert.Single(jobs, j => j.Stage == Stage.Develop);
        Assert.Equal("ozellik/aaaaaaa3", develop.Branch);
        Assert.All(jobs.Where(j => j.Stage != Stage.Develop), j => Assert.Null(j.Branch));
        Assert.All(await store.ListAsync(null, Ct), j =>
        {
            Assert.Equal(JobReason.Initial, j.Reason);
            Assert.Null(j.FeatureSeq);
            Assert.Null(j.Note);
            Assert.Null(j.Model);
            Assert.Null(j.Usage);
            Assert.Null(j.Quality);
        });
        var review = Assert.Single(jobs, j => j.Stage == Stage.Review);
        Assert.Equal(JobStatus.WaitingGate, review.Status);
    }

    [Fact]
    public async Task Migrated_v3_project_waiting_at_the_merge_gate_still_continues_the_chain()
    {
        _db.CopyFixture("bridge-v3.db");
        var store = _db.CreateStore();
        var review = Guid.Parse("aaaaaaa5-5555-4555-8555-555555555555");

        Assert.NotNull(await store.TryMoveAsync(review, JobStatus.WaitingGate, JobStatus.Approved, new JobPatch(), "kullanici", EventType.Gate, "Onay", Ct));
        var merge = await store.CreateNextAsync(review, new NextJob(Stage.Merge, "fikir"), Ct);

        Assert.Equal(Stage.Merge, merge?.Stage);
    }

    [Fact]
    public void Migrated_v3_database_accepts_new_stage_status_and_reason_and_keeps_the_checks()
    {
        _db.CopyFixture("bridge-v3.db");
        _db.CreateStore();
        using var conn = _db.OpenRaw();

        using (var cmd = conn.CreateCommand())
        {
            cmd.CommandText = "UPDATE jobs SET stage = 'plan', status = 'revised' WHERE id = 'aaaaaaa1-1111-4111-8111-111111111111'";
            Assert.Equal(1, cmd.ExecuteNonQuery());
        }
        foreach (var bad in new[]
        {
            "UPDATE jobs SET stage = 'dogrulama'", "UPDATE jobs SET status = 'bitti'", "UPDATE jobs SET reason = 'baska'",
            "INSERT INTO features (project_id, seq, kind, title, summary, created_at) VALUES ('bakkal-takip', 1, 'baska', 't', 's', 1)",
        })
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = bad;
            Assert.Throws<SqliteException>(() => cmd.ExecuteNonQuery());
        }
    }

    [Fact]
    public void Second_open_of_migrated_v3_changes_nothing()
    {
        _db.CopyFixture("bridge-v3.db");
        _db.CreateStore();
        var before = Snapshot();

        _db.CreateStore();

        Assert.Equal(before, Snapshot());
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

    [Fact]
    public void Embedded_schema_creates_source_idea_id_as_the_last_project_column()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(_db.Path)!);
        using var conn = _db.OpenRaw();
        using var schema = typeof(SqliteJobStore).Assembly.GetManifestResourceStream("FounderOs.Bridge.Infrastructure.Schema.sql")!;
        using var reader = new StreamReader(schema);
        using var command = conn.CreateCommand();
        command.CommandText = reader.ReadToEnd();
        command.ExecuteNonQuery();

        Assert.Equal(1, Scalar(conn, "SELECT count(*) FROM pragma_table_info('projects') WHERE name='source_idea_id'"));
        Assert.Equal("source_idea_id|TEXT|0", Assert.Single(Rows(conn,
            "SELECT name, type, [notnull] FROM pragma_table_info('projects') ORDER BY cid DESC LIMIT 1")));
    }

    [Fact]
    public void V4_fixture_is_a_v4_database()
    {
        _db.CopyFixture("bridge-v4.db");
        using var conn = _db.OpenRaw();

        Assert.Equal(4, Scalar(conn, "PRAGMA user_version"));
        Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM sqlite_master WHERE name = 'goals'"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM projects"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM jobs"));
        Assert.Equal(3, Scalar(conn, "SELECT count(*) FROM events"));
        Assert.Equal(2, Scalar(conn, "SELECT count(*) FROM features"));
    }

    [Fact]
    public async Task V4_database_is_migrated_to_v6_and_keeps_existing_data()
    {
        _db.CopyFixture("bridge-v4.db");
        var before = ReadProjectData(includeGoals: false);
        using var schema = _db.OpenRaw();
        const string unchangedSchema = """
            SELECT type, name, sql FROM sqlite_master
            WHERE name NOT IN ('projects', 'goals', 'goals_active', 'sqlite_autoindex_goals_1')
            ORDER BY type, name
            """;
        var schemaBefore = Rows(schema, unchangedSchema);

        var store = _db.CreateStore();

        using (var conn = _db.OpenRaw())
        {
            Assert.Equal(6, Scalar(conn, "PRAGMA user_version"));
            Assert.Equal(schemaBefore, Rows(conn, unchangedSchema));
            Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM goals"));
            Assert.Equal(1, Scalar(conn, "SELECT count(*) FROM sqlite_master WHERE type = 'index' AND name = 'goals_active'"));
            Assert.Equal(0, Scalar(conn, "SELECT count(*) FROM projects WHERE source_idea_id IS NOT NULL"));
            Assert.Empty(Rows(conn, "PRAGMA foreign_key_check"));
        }
        Assert.Equal(before, ReadProjectData(includeGoals: false));
        Assert.Single(await store.ListProjectsAsync(Ct));
        Assert.Single(await store.ListArchivedProjectsAsync(Ct));
        Assert.Equal(2, (await store.ListFeaturesAsync("kafe-defteri", Ct)).Count);
        Assert.Equal(3, (await store.ReadProjectEventsAsync("kafe-defteri", 0, Ct)).Count);
    }

    [Fact]
    public void V5_database_is_migrated_to_v6_and_keeps_projects_jobs_events_features_and_goals()
    {
        CreatePopulatedV5(_db);
        var before = ReadProjectData(includeGoals: true);

        _db.CreateStore();

        using (var migrated = _db.OpenRaw())
        {
            Assert.Equal(6, Scalar(migrated, "PRAGMA user_version"));
            Assert.Equal(0, Scalar(migrated, "SELECT count(*) FROM projects WHERE source_idea_id IS NOT NULL"));
            Assert.Empty(Rows(migrated, "PRAGMA foreign_key_check"));
        }
        Assert.Equal(before, ReadProjectData(includeGoals: true));

        var migratedSchema = Snapshot();
        _db.CreateStore();

        Assert.Equal(migratedSchema, Snapshot());
        Assert.Equal(before, ReadProjectData(includeGoals: true));
    }

    internal static void CreatePopulatedV5(TempDb db)
    {
        db.CopyFixture("bridge-v4.db");
        using (var conn = db.OpenRaw())
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = """
                CREATE TABLE goals (
                    id TEXT PRIMARY KEY,
                    title TEXT NOT NULL,
                    horizon TEXT NOT NULL CHECK (horizon IN ('day', 'week', 'month', 'quarter')),
                    created_at INTEGER NOT NULL,
                    archived_at INTEGER
                );
                CREATE INDEX goals_active ON goals (archived_at, horizon, created_at);
                INSERT INTO goals (id, title, horizon, created_at, archived_at) VALUES
                    ('aktif', 'Birinci hedef', 'week', 1, NULL),
                    ('arsivli', 'İkinci hedef', 'month', 2, 3);
                PRAGMA user_version = 5;
                """;
            cmd.ExecuteNonQuery();
        }
    }

    private string[] ReadProjectData(bool includeGoals)
    {
        using var conn = _db.OpenRaw();
        var rows = Rows(conn, "SELECT rowid, id, name, idea, created_at, archived_at FROM projects ORDER BY rowid")
            .Concat(Rows(conn, "SELECT rowid, * FROM jobs ORDER BY rowid"))
            .Concat(Rows(conn, "SELECT rowid, * FROM events ORDER BY rowid"))
            .Concat(Rows(conn, "SELECT rowid, * FROM features ORDER BY rowid"));
        return includeGoals ? rows.Concat(Rows(conn, "SELECT rowid, * FROM goals ORDER BY rowid")).ToArray() : rows.ToArray();
    }

    [Fact]
    public void Second_open_of_migrated_v4_changes_nothing()
    {
        _db.CopyFixture("bridge-v4.db");
        _db.CreateStore();
        var before = Snapshot();

        _db.CreateStore();

        Assert.Equal(before, Snapshot());
    }

    [Theory]
    [InlineData(null)]
    [InlineData("bridge-v4.db")]
    public void Goals_table_checks_the_horizon_and_requires_title_and_time(string? fixture)
    {
        if (fixture is not null)
        {
            _db.CopyFixture(fixture);
        }
        _db.CreateStore();
        using var conn = _db.OpenRaw();

        foreach (var horizon in new[] { "day", "week", "month", "quarter" })
        {
            using var ok = conn.CreateCommand();
            ok.CommandText = $"INSERT INTO goals (id, title, horizon, created_at) VALUES ('{horizon}', 'Hedef', '{horizon}', 1)";
            Assert.Equal(1, ok.ExecuteNonQuery());
        }
        foreach (var bad in new[]
        {
            "INSERT INTO goals (id, title, horizon, created_at) VALUES ('a', 'Hedef', 'year', 1)",
            "INSERT INTO goals (id, title, horizon, created_at) VALUES ('b', 'Hedef', 'Day', 1)",
            "INSERT INTO goals (id, title, horizon, created_at) VALUES ('c', NULL, 'day', 1)",
            "INSERT INTO goals (id, title, horizon, created_at) VALUES ('d', 'Hedef', 'day', NULL)",
            "INSERT INTO goals (id, title, horizon, created_at) VALUES ('day', 'Aynı kimlik', 'day', 1)",
        })
        {
            using var cmd = conn.CreateCommand();
            cmd.CommandText = bad;
            Assert.Throws<SqliteException>(() => cmd.ExecuteNonQuery());
        }
    }
}
