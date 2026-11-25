using System.Data;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Infrastructure;

public sealed class SqliteJobStore(string dbPath, IClock clock) : IJobStore
{
    private const string JobColumns =
        "id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at";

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
        using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;
        cmd.ExecuteNonQuery();
    }

    public async Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct)
    {
        var now = clock.UtcNow;
        var job = new Job(Guid.NewGuid(), projectId, stage, input, JobStatus.Queued, null, null, null, null, now, now);
        await using var conn = await OpenAsync(ct);
        await using var tx = (SqliteTransaction)await conn.BeginTransactionAsync(ct);
        await using (var cmd = conn.CreateCommand())
        {
            cmd.Transaction = tx;
            cmd.CommandText = $"INSERT INTO jobs ({JobColumns}) VALUES ($id, $p, $stage, $input, $status, NULL, NULL, NULL, NULL, $now, $now)";
            cmd.Parameters.AddWithValue("$id", Key(job.Id));
            cmd.Parameters.AddWithValue("$p", projectId);
            cmd.Parameters.AddWithValue("$stage", Names.Of(stage));
            cmd.Parameters.AddWithValue("$input", input);
            cmd.Parameters.AddWithValue("$status", Names.Of(JobStatus.Queued));
            cmd.Parameters.AddWithValue("$now", now.ToUnixTimeMilliseconds());
            await cmd.ExecuteNonQueryAsync(ct);
        }
        await InsertEventAsync(conn, tx, job.Id, "kopru", EventType.Status, "Sıraya alındı", now, ct);
        await tx.CommitAsync(ct);
        return Normalize(job);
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
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT seq, ts, agent, type, text FROM events WHERE job_id = $id AND seq > $after ORDER BY seq";
        cmd.Parameters.AddWithValue("$id", Key(id));
        cmd.Parameters.AddWithValue("$after", afterSeq);
        var list = new List<BridgeEvent>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            list.Add(new BridgeEvent(id, r.GetInt64(0), FromMs(r.GetInt64(1)), r.GetString(2),
                Names.Parse<EventType>(r.GetString(3)), r.GetString(4)));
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
            RETURNING seq
            """;
        cmd.Parameters.AddWithValue("$id", Key(id));
        cmd.Parameters.AddWithValue("$ts", now.ToUnixTimeMilliseconds());
        cmd.Parameters.AddWithValue("$agent", agent);
        cmd.Parameters.AddWithValue("$type", Names.Of(type));
        cmd.Parameters.AddWithValue("$text", text);
        var seq = (long)(await cmd.ExecuteScalarAsync(ct))!;
        return new BridgeEvent(id, seq, FromMs(now.ToUnixTimeMilliseconds()), agent, type, text);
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
                FromMs(r.GetInt64(10))));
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
