using System.Data;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Infrastructure;

public sealed class SqliteJobStore(string dbPath, IClock clock) : IJobStore
{
    private const string JobColumns =
        "id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at, " +
        "feature_seq, reason, note, branch, model, usage, quality";

    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web)
    {
        // Türkçe karakterler olduğu gibi saklanır (\uXXXX kaçışı yok).
        Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
    };

    private readonly string _connectionString = new SqliteConnectionStringBuilder
    {
        DataSource = dbPath,
        ForeignKeys = true,
        DefaultTimeout = 30,
    }.ToString();

    public void Initialize()
    {
        var dir = Path.GetDirectoryName(Path.GetFullPath(dbPath));
        if (!string.IsNullOrEmpty(dir))
        {
            Directory.CreateDirectory(dir);
        }
        using var stream = typeof(SqliteJobStore).Assembly.GetManifestResourceStream("FounderOs.Bridge.Infrastructure.Schema.sql")
            ?? throw new InvalidOperationException("Şema kaynağı bulunamadı.");
        using var reader = new StreamReader(stream);
        var sql = reader.ReadToEnd();
        using var conn = Open();
        Migrations.Apply(conn, sql);
    }

    public async Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct)
    {
        var now = clock.UtcNow;
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        // K1 yolu: proje kaydı yoksa geçişteki kuralla açılır (ad = kimlik, fikir = girdi).
        await InsertProjectAsync(conn, tx, projectId, projectId, input, now, ct);
        var job = await InsertJobAsync(conn, tx, projectId, new NextJob(stage, input), now, ct);
        await tx.CommitAsync(ct);
        return job;
    }

    public async Task<Project?> GetProjectAsync(string id, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return (await QueryProjectsAsync(conn, "WHERE id = $id", ct, ("$id", id))).SingleOrDefault();
    }

    public async Task<IReadOnlyList<Project>> ListProjectsAsync(CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return await QueryProjectsAsync(conn, "WHERE archived_at IS NULL ORDER BY created_at DESC, rowid DESC", ct);
    }

    public async Task<IReadOnlyList<Project>> ListArchivedProjectsAsync(CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return await QueryProjectsAsync(conn, "WHERE archived_at IS NOT NULL ORDER BY created_at DESC, rowid DESC", ct);
    }

    public async Task<bool> ArchiveProjectAsync(string id, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            UPDATE projects SET archived_at = COALESCE(archived_at, $now)
            WHERE id = $id
              AND NOT EXISTS (SELECT 1 FROM jobs WHERE project_id = $id AND status IN ('queued', 'running'))
            """;
        cmd.Parameters.AddWithValue("$id", id);
        cmd.Parameters.AddWithValue("$now", clock.UtcNow.ToUnixTimeMilliseconds());
        return await cmd.ExecuteNonQueryAsync(ct) == 1;
    }

    public async Task<(Project Project, Job FirstJob)?> CreateProjectAsync(string id, string name, string idea, CancellationToken ct,
        string? overrideReason = null, string? sourceIdeaId = null)
    {
        var now = clock.UtcNow;
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        if (!await InsertProjectAsync(conn, tx, id, name, idea, now, ct, sourceIdeaId))
        {
            await tx.RollbackAsync(ct);
            return null;
        }
        var job = await InsertJobAsync(conn, tx, id, new NextJob(Stage.Research, idea), now, ct);
        if (overrideReason is not null)
        {
            await InsertEventAsync(conn, tx, job.Id, "kullanici", EventType.Status, "Sınır aşıldı: " + overrideReason, now, ct);
        }
        await tx.CommitAsync(ct);
        return (new Project(id, name, idea, FromMs(now.ToUnixTimeMilliseconds()), SourceIdeaId: sourceIdeaId), job);
    }

    public async Task<DateTimeOffset?> LastEventAtAsync(string projectId, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT MAX(e.ts) FROM events e JOIN jobs j ON j.id = e.job_id WHERE j.project_id = $p";
        cmd.Parameters.AddWithValue("$p", projectId);
        return await cmd.ExecuteScalarAsync(ct) is long ms ? FromMs(ms) : null;
    }

    public async Task<LastActivity?> LastActivityAsync(string projectId, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            SELECT e.agent, e.type, e.text, e.ts, j.stage
            FROM events e JOIN jobs j ON j.id = e.job_id
            WHERE j.project_id = $p AND e.type <> 'message'
            ORDER BY e.rowid DESC
            LIMIT 1
            """;
        cmd.Parameters.AddWithValue("$p", projectId);
        await using var r = await cmd.ExecuteReaderAsync(ct);
        return await r.ReadAsync(ct)
            ? new LastActivity(r.GetString(0), Names.Parse<EventType>(r.GetString(1)), r.GetString(2), FromMs(r.GetInt64(3)),
                Names.Parse<Stage>(r.GetString(4)))
            : null;
    }

    public async Task<Job?> CreateNextAsync(Guid after, NextJob next, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        // BEGIN IMMEDIATE: yazma kilidi baştan alınır; denetim ile yazma arasına başka yazıcı giremez.
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        string? projectId = null;
        long latestCreated = 0;
        await using (var cmd = conn.CreateCommand())
        {
            cmd.Transaction = tx;
            cmd.CommandText = """
                SELECT l.project_id, l.created_at, l.id
                FROM jobs a
                JOIN jobs l ON l.project_id = a.project_id
                JOIN projects p ON p.id = a.project_id
                WHERE a.id = $after AND p.archived_at IS NULL
                ORDER BY l.created_at DESC, l.rowid DESC
                LIMIT 1
                """;
            cmd.Parameters.AddWithValue("$after", Key(after));
            await using var r = await cmd.ExecuteReaderAsync(ct);
            if (await r.ReadAsync(ct) && r.GetString(2) == Key(after))
            {
                projectId = r.GetString(0);
                latestCreated = r.GetInt64(1);
            }
        }
        if (projectId is null)
        {
            await tx.RollbackAsync(ct);
            return null;
        }
        // Madde, zincir onu bekleyen sayıp işi oluşturana dek çıkarıldıysa iş açılmaz (çıkarma ile iş açma arasındaki yarış).
        if (next.FeatureSeq is { } featureSeq)
        {
            await using var dropped = conn.CreateCommand();
            dropped.Transaction = tx;
            dropped.CommandText = "SELECT 1 FROM features WHERE project_id = $p AND seq = $seq AND dropped_at IS NOT NULL";
            dropped.Parameters.AddWithValue("$p", projectId);
            dropped.Parameters.AddWithValue("$seq", featureSeq);
            if (await dropped.ExecuteScalarAsync(ct) is not null)
            {
                await tx.RollbackAsync(ct);
                return null;
            }
        }
        // Saat geri gitse bile yeni iş projenin son işi olur.
        var now = clock.UtcNow;
        if (now.ToUnixTimeMilliseconds() < latestCreated)
        {
            now = FromMs(latestCreated);
        }
        var job = await InsertJobAsync(conn, tx, projectId, next, now, ct);
        await tx.CommitAsync(ct);
        return job;
    }

    public async Task<IReadOnlyList<Feature>> ListFeaturesAsync(string projectId, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = FeatureSelect + " WHERE project_id = $p ORDER BY seq";
        cmd.Parameters.AddWithValue("$p", projectId);
        var list = new List<Feature>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            list.Add(ReadFeature(r));
        }
        return list;
    }

    public async Task ReplaceRoadmapAsync(string projectId, IReadOnlyList<(string Title, string Summary)> items, CancellationToken ct)
    {
        var now = clock.UtcNow;
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        await using (var check = conn.CreateCommand())
        {
            check.Transaction = tx;
            check.CommandText = "SELECT EXISTS (SELECT 1 FROM jobs WHERE project_id = $p AND feature_seq IS NOT NULL)";
            check.Parameters.AddWithValue("$p", projectId);
            if (Convert.ToInt64(await check.ExecuteScalarAsync(ct)) != 0)
            {
                await tx.RollbackAsync(ct);
                throw new InvalidOperationException("Yol haritasında işi olan madde var; harita değiştirilemez.");
            }
        }
        await using (var delete = conn.CreateCommand())
        {
            delete.Transaction = tx;
            delete.CommandText = "DELETE FROM features WHERE project_id = $p";
            delete.Parameters.AddWithValue("$p", projectId);
            await delete.ExecuteNonQueryAsync(ct);
        }
        for (var i = 0; i < items.Count; i++)
        {
            await using var insert = conn.CreateCommand();
            insert.Transaction = tx;
            insert.CommandText = """
                INSERT INTO features (project_id, seq, kind, title, summary, ref_seq, created_at, dropped_at)
                VALUES ($p, $seq, 'feature', $title, $summary, NULL, $now, NULL)
                """;
            insert.Parameters.AddWithValue("$p", projectId);
            insert.Parameters.AddWithValue("$seq", i + 1);
            insert.Parameters.AddWithValue("$title", items[i].Title);
            insert.Parameters.AddWithValue("$summary", items[i].Summary);
            insert.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
            await insert.ExecuteNonQueryAsync(ct);
        }
        await tx.CommitAsync(ct);
    }

    public async Task<Feature> AddFeatureAsync(string projectId, FeatureKind kind, string title, string summary, int? refSeq, CancellationToken ct)
    {
        var now = clock.UtcNow;
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = $"""
            INSERT INTO features (project_id, seq, kind, title, summary, ref_seq, created_at, dropped_at)
            VALUES ($p, (SELECT COALESCE(MAX(seq), 0) + 1 FROM features WHERE project_id = $p), $kind, $title, $summary, $ref, $now, NULL)
            RETURNING {FeatureColumns}
            """;
        cmd.Parameters.AddWithValue("$p", projectId);
        cmd.Parameters.AddWithValue("$kind", Names.Of(kind));
        cmd.Parameters.AddWithValue("$title", title);
        cmd.Parameters.AddWithValue("$summary", summary);
        cmd.Parameters.AddWithValue("$ref", (object?)refSeq ?? DBNull.Value);
        cmd.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
        await using var r = await cmd.ExecuteReaderAsync(ct);
        await r.ReadAsync(ct);
        return ReadFeature(r);
    }

    public async Task<bool> DropFeatureAsync(string projectId, int seq, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            UPDATE features SET dropped_at = $now
            WHERE project_id = $p AND seq = $seq AND dropped_at IS NULL
              AND (
                NOT EXISTS (SELECT 1 FROM jobs WHERE project_id = $p AND feature_seq = $seq)
                OR (
                  EXISTS (SELECT 1 FROM projects WHERE id = $p AND archived_at IS NULL)
                  AND EXISTS (
                    SELECT 1 FROM (
                      SELECT feature_seq, status FROM jobs WHERE project_id = $p ORDER BY created_at DESC, rowid DESC LIMIT 1
                    ) AS last
                    WHERE last.feature_seq = $seq AND last.status IN ('failed', 'cancelled')
                  )
                )
              )
            """;
        cmd.Parameters.AddWithValue("$p", projectId);
        cmd.Parameters.AddWithValue("$seq", seq);
        cmd.Parameters.AddWithValue("$now", clock.UtcNow.ToUnixTimeMilliseconds());
        return await cmd.ExecuteNonQueryAsync(ct) == 1;
    }

    private const string FeatureColumns = "project_id, seq, kind, title, summary, ref_seq, created_at, dropped_at";
    private const string FeatureSelect = "SELECT " + FeatureColumns + " FROM features";

    private static Feature ReadFeature(SqliteDataReader r) => new(
        r.GetString(0), r.GetInt32(1), Names.Parse<FeatureKind>(r.GetString(2)), r.GetString(3), r.GetString(4),
        r.IsDBNull(5) ? null : r.GetInt32(5), FromMs(r.GetInt64(6)), r.IsDBNull(7) ? null : FromMs(r.GetInt64(7)));

    public async Task<IReadOnlyList<BridgeEvent>> ReadProjectEventsAsync(string projectId, long afterGlobalId, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return await QueryEventsAsync(conn,
            "WHERE e.job_id IN (SELECT id FROM jobs WHERE project_id = $p) AND e.rowid > $after ORDER BY e.rowid", ct,
            ("$p", projectId), ("$after", afterGlobalId));
    }

    private static async Task<bool> InsertProjectAsync(SqliteConnection conn, SqliteTransaction tx,
        string id, string name, string idea, DateTimeOffset now, CancellationToken ct, string? sourceIdeaId = null)
    {
        await using var cmd = conn.CreateCommand();
        cmd.Transaction = tx;
        cmd.CommandText = """
            INSERT INTO projects (id, name, idea, created_at, source_idea_id)
            VALUES ($id, $name, $idea, $now, $sourceIdeaId) ON CONFLICT (id) DO NOTHING
            """;
        cmd.Parameters.AddWithValue("$id", id);
        cmd.Parameters.AddWithValue("$name", name);
        cmd.Parameters.AddWithValue("$idea", idea);
        cmd.Parameters.AddWithValue("$sourceIdeaId", (object?)sourceIdeaId ?? DBNull.Value);
        cmd.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
        return await cmd.ExecuteNonQueryAsync(ct) == 1;
    }

    private static async Task<Job> InsertJobAsync(SqliteConnection conn, SqliteTransaction tx,
        string projectId, NextJob next, DateTimeOffset now, CancellationToken ct)
    {
        var job = new Job(next.Id ?? Guid.NewGuid(), projectId, next.Stage, next.Input, JobStatus.Queued, null, null, null, null, now, now,
            next.FeatureSeq, next.Reason, next.Note, next.Branch, next.Model);
        await using (var cmd = conn.CreateCommand())
        {
            cmd.Transaction = tx;
            cmd.CommandText = $"INSERT INTO jobs ({JobColumns}) VALUES ($id, $p, $stage, $input, $status, NULL, NULL, NULL, NULL, $now, $now, " +
                "$feature, $reason, $note, $branch, $model, NULL, NULL)";
            cmd.Parameters.AddWithValue("$id", Key(job.Id));
            cmd.Parameters.AddWithValue("$p", projectId);
            cmd.Parameters.AddWithValue("$stage", Names.Of(next.Stage));
            cmd.Parameters.AddWithValue("$input", next.Input);
            cmd.Parameters.AddWithValue("$status", Names.Of(JobStatus.Queued));
            cmd.Parameters.AddWithValue("$feature", (object?)next.FeatureSeq ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$reason", Names.Of(next.Reason));
            cmd.Parameters.AddWithValue("$note", (object?)next.Note ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$branch", (object?)next.Branch ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$model", (object?)next.Model ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
            await cmd.ExecuteNonQueryAsync(ct);
        }
        await InsertEventAsync(conn, tx, job.Id, "kopru", EventType.Status, "Sıraya alındı", now, ct);
        return Normalize(job);
    }

    private static async Task<List<Project>> QueryProjectsAsync(SqliteConnection conn, string tail, CancellationToken ct,
        params (string Name, object Value)[] parameters)
    {
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = $"SELECT id, name, idea, created_at, archived_at, source_idea_id FROM projects {tail}";
        foreach (var (name, value) in parameters)
        {
            cmd.Parameters.AddWithValue(name, value);
        }
        var list = new List<Project>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            list.Add(new Project(r.GetString(0), r.GetString(1), r.GetString(2), FromMs(r.GetInt64(3)),
                r.IsDBNull(4) ? null : FromMs(r.GetInt64(4)), r.IsDBNull(5) ? null : r.GetString(5)));
        }
        return list;
    }

    public async Task<Job?> GetAsync(Guid id, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return (await QueryJobsAsync(conn, "WHERE id = $id", ct, ("$id", Key(id)))).SingleOrDefault();
    }

    public async Task<IReadOnlyList<Job>> ListAsync(string? projectId, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return projectId is null
            ? await QueryJobsAsync(conn, "ORDER BY created_at DESC, rowid DESC", ct)
            : await QueryJobsAsync(conn, "WHERE project_id = $p ORDER BY created_at DESC, rowid DESC", ct, ("$p", projectId));
    }

    public async Task<IReadOnlyList<Job>> ListByStatusAsync(JobStatus status, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return await QueryJobsAsync(conn, "WHERE status = $s ORDER BY created_at, rowid", ct, ("$s", Names.Of(status)));
    }

    public async Task<int> CountMovedToAsync(JobStatus status, DateTimeOffset since, DateTimeOffset until, CancellationToken ct)
    {
        if (Enum.GetValues<JobStatus>().Any(to => JobTransitions.CanMove(status, to)))
        {
            throw new ArgumentException($"Yalnız son durum sayılır: {status}.", nameof(status));
        }
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT count(*) FROM jobs WHERE status = $s AND updated_at > $since AND updated_at <= $until";
        cmd.Parameters.AddWithValue("$s", Names.Of(status));
        cmd.Parameters.AddWithValue("$since", since.ToUnixTimeMilliseconds());
        cmd.Parameters.AddWithValue("$until", until.ToUnixTimeMilliseconds());
        return Convert.ToInt32(await cmd.ExecuteScalarAsync(ct));
    }

    public async Task<BridgeEvent?> TryMoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch,
        string agent, EventType type, string text, CancellationToken ct)
    {
        if (!JobTransitions.CanMove(from, to))
        {
            throw new InvalidOperationException($"İzinsiz durum geçişi: {from} → {to}.");
        }
        var now = clock.UtcNow;
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        await using (var cmd = conn.CreateCommand())
        {
            cmd.Transaction = tx;
            cmd.CommandText = """
                UPDATE jobs SET status = $to,
                    session_id = COALESCE($sid, session_id),
                    result = COALESCE($result, result),
                    error = COALESCE($error, error),
                    decision_note = COALESCE($note, decision_note),
                    usage = COALESCE($usage, usage),
                    quality = COALESCE($quality, quality),
                    updated_at = $now
                WHERE id = $id AND status = $from
                """;
            cmd.Parameters.AddWithValue("$to", Names.Of(to));
            cmd.Parameters.AddWithValue("$from", Names.Of(from));
            cmd.Parameters.AddWithValue("$id", Key(id));
            cmd.Parameters.AddWithValue("$sid", (object?)patch.SessionId ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$result", (object?)patch.Result ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$error", (object?)patch.Error ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$note", (object?)patch.DecisionNote ?? DBNull.Value);
            cmd.Parameters.AddWithValue("$usage", patch.Usage is null ? DBNull.Value : JsonSerializer.Serialize(patch.Usage, Json));
            cmd.Parameters.AddWithValue("$quality", patch.Quality is null ? DBNull.Value : JsonSerializer.Serialize(patch.Quality, Json));
            cmd.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
            if (await cmd.ExecuteNonQueryAsync(ct) == 0)
            {
                await tx.RollbackAsync(ct);
                return null;
            }
        }
        var e = await InsertEventAsync(conn, tx, id, agent, type, text, now, ct);
        await tx.CommitAsync(ct);
        return e;
    }

    public async Task<BridgeEvent> AppendEventAsync(Guid id, string agent, EventType type, string text, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        var e = await InsertEventAsync(conn, tx, id, agent, type, text, clock.UtcNow, ct);
        await tx.CommitAsync(ct);
        return e;
    }

    public async Task<IReadOnlyList<BridgeEvent>> ReadEventsAsync(Guid id, long afterSeq, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        return await QueryEventsAsync(conn, "WHERE e.job_id = $id AND e.seq > $after ORDER BY e.seq", ct,
            ("$id", Key(id)), ("$after", afterSeq));
    }

    // GlobalId = events.rowid. Olaylar silinmez ve VACUUM çalıştırılmaz; rowid ekleme sırasıyla artar.
    private static async Task<List<BridgeEvent>> QueryEventsAsync(SqliteConnection conn, string tail, CancellationToken ct,
        params (string Name, object Value)[] parameters)
    {
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = $"SELECT e.job_id, e.seq, e.ts, e.agent, e.type, e.text, e.rowid FROM events e {tail}";
        foreach (var (name, value) in parameters)
        {
            cmd.Parameters.AddWithValue(name, value);
        }
        var list = new List<BridgeEvent>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            list.Add(new BridgeEvent(Guid.Parse(r.GetString(0)), r.GetInt64(1), FromMs(r.GetInt64(2)), r.GetString(3),
                Names.Parse<EventType>(r.GetString(4)), r.GetString(5), r.GetInt64(6)));
        }
        return list;
    }

    private static async Task<BridgeEvent> InsertEventAsync(SqliteConnection conn, SqliteTransaction tx, Guid id,
        string agent, EventType type, string text, DateTimeOffset now, CancellationToken ct)
    {
        await using var cmd = conn.CreateCommand();
        cmd.Transaction = tx;
        cmd.CommandText = """
            INSERT INTO events (job_id, seq, ts, agent, type, text)
            VALUES ($id, (SELECT COALESCE(MAX(seq), 0) + 1 FROM events WHERE job_id = $id), $ts, $agent, $type, $text)
            RETURNING seq, rowid
            """;
        cmd.Parameters.AddWithValue("$id", Key(id));
        cmd.Parameters.AddWithValue("$ts", now.ToUnixTimeMilliseconds());
        cmd.Parameters.AddWithValue("$agent", agent);
        cmd.Parameters.AddWithValue("$type", Names.Of(type));
        cmd.Parameters.AddWithValue("$text", text);
        await using var r = await cmd.ExecuteReaderAsync(ct);
        await r.ReadAsync(ct);
        return new BridgeEvent(id, r.GetInt64(0), FromMs(now.ToUnixTimeMilliseconds()), agent, type, text, r.GetInt64(1));
    }

    private static async Task<List<Job>> QueryJobsAsync(SqliteConnection conn, string tail, CancellationToken ct,
        params (string Name, object Value)[] parameters)
    {
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = $"SELECT {JobColumns} FROM jobs {tail}";
        foreach (var (name, value) in parameters)
        {
            cmd.Parameters.AddWithValue(name, value);
        }
        var list = new List<Job>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            list.Add(new Job(
                Guid.Parse(r.GetString(0)),
                r.GetString(1),
                Names.Parse<Stage>(r.GetString(2)),
                r.GetString(3),
                Names.Parse<JobStatus>(r.GetString(4)),
                r.IsDBNull(5) ? null : r.GetString(5),
                r.IsDBNull(6) ? null : r.GetString(6),
                r.IsDBNull(7) ? null : r.GetString(7),
                r.IsDBNull(8) ? null : r.GetString(8),
                FromMs(r.GetInt64(9)),
                FromMs(r.GetInt64(10)),
                r.IsDBNull(11) ? null : r.GetInt32(11),
                Names.Parse<JobReason>(r.GetString(12)),
                r.IsDBNull(13) ? null : r.GetString(13),
                r.IsDBNull(14) ? null : r.GetString(14),
                r.IsDBNull(15) ? null : r.GetString(15),
                r.IsDBNull(16) ? null : JsonSerializer.Deserialize<RunUsage>(r.GetString(16), Json),
                r.IsDBNull(17) ? null : JsonSerializer.Deserialize<QualityVerdict>(r.GetString(17), Json)));
        }
        return list;
    }

    private SqliteConnection Open()
    {
        var conn = new SqliteConnection(_connectionString);
        conn.Open();
        return conn;
    }

    private async Task<SqliteConnection> OpenAsync(CancellationToken ct)
    {
        var conn = new SqliteConnection(_connectionString);
        await conn.OpenAsync(ct);
        return conn;
    }

    // Zaman milisaniyeye yuvarlanarak saklanır; dönen kayıt da aynı yuvarlamayı taşır.
    private static Job Normalize(Job job) => job with
    {
        CreatedAt = FromMs(job.CreatedAt.ToUnixTimeMilliseconds()),
        UpdatedAt = FromMs(job.UpdatedAt.ToUnixTimeMilliseconds()),
    };

    private static DateTimeOffset FromMs(long ms) => DateTimeOffset.FromUnixTimeMilliseconds(ms);

    private static string Key(Guid id) => id.ToString("D");
}
