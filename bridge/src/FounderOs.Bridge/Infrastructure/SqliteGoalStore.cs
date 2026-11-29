using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// <c>goals</c> tablosu. Şemayı kurmaz: veritabanı <see cref="SqliteJobStore.Initialize"/> ile güncel sürüme geçirilmiş olmalıdır.
/// </summary>
public sealed class SqliteGoalStore(string dbPath, IClock clock) : IGoalStore
{
    private const string Columns = "id, title, horizon, created_at, archived_at";

    private const string HorizonOrder = "CASE horizon WHEN 'day' THEN 0 WHEN 'week' THEN 1 WHEN 'month' THEN 2 WHEN 'quarter' THEN 3 END";

    private readonly string _connectionString = new SqliteConnectionStringBuilder
    {
        DataSource = dbPath,
        ForeignKeys = true,
        DefaultTimeout = 30,
    }.ToString();

    public async Task<IReadOnlyList<Goal>> ListActiveAsync(CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = $"SELECT {Columns} FROM goals WHERE archived_at IS NULL ORDER BY {HorizonOrder}, created_at, rowid";
        return await ReadAsync(cmd, ct);
    }

    public async Task<Goal?> AddAsync(string title, GoalHorizon horizon, CancellationToken ct)
    {
        var goal = new Goal(Guid.NewGuid(), title, horizon, FromMs(clock.UtcNow.ToUnixTimeMilliseconds()), null);
        await using var conn = await OpenAsync(ct);
        // BEGIN IMMEDIATE: yazma kilidi sayımdan önce alınır; ikinci bir ekleme bu transaction bitene dek bekler.
        await using var tx = conn.BeginTransaction(deferred: false);
        await using (var count = conn.CreateCommand())
        {
            count.Transaction = tx;
            count.CommandText = "SELECT count(*) FROM goals WHERE archived_at IS NULL AND horizon = $h";
            count.Parameters.AddWithValue("$h", Goals.ToWire(horizon));
            if (!Goals.HasRoom(Convert.ToInt32(await count.ExecuteScalarAsync(ct))))
            {
                await tx.RollbackAsync(ct);
                return null;
            }
        }
        await using (var insert = conn.CreateCommand())
        {
            insert.Transaction = tx;
            insert.CommandText = "INSERT INTO goals (id, title, horizon, created_at) VALUES ($id, $t, $h, $c)";
            insert.Parameters.AddWithValue("$id", Key(goal.Id));
            insert.Parameters.AddWithValue("$t", goal.Title);
            insert.Parameters.AddWithValue("$h", Goals.ToWire(horizon));
            insert.Parameters.AddWithValue("$c", goal.CreatedAt.ToUnixTimeMilliseconds());
            await insert.ExecuteNonQueryAsync(ct);
        }
        await tx.CommitAsync(ct);
        return goal;
    }

    public async Task<Goal?> ArchiveAsync(Guid id, CancellationToken ct)
    {
        await using var conn = await OpenAsync(ct);
        await using var tx = conn.BeginTransaction(deferred: false);
        await using (var update = conn.CreateCommand())
        {
            update.Transaction = tx;
            update.CommandText = "UPDATE goals SET archived_at = $now WHERE id = $id AND archived_at IS NULL";
            update.Parameters.AddWithValue("$id", Key(id));
            update.Parameters.AddWithValue("$now", clock.UtcNow.ToUnixTimeMilliseconds());
            await update.ExecuteNonQueryAsync(ct);
        }
        await using var select = conn.CreateCommand();
        select.Transaction = tx;
        select.CommandText = $"SELECT {Columns} FROM goals WHERE id = $id";
        select.Parameters.AddWithValue("$id", Key(id));
        var goal = (await ReadAsync(select, ct)).SingleOrDefault();
        await tx.CommitAsync(ct);
        return goal;
    }

    private static async Task<IReadOnlyList<Goal>> ReadAsync(SqliteCommand cmd, CancellationToken ct)
    {
        var goals = new List<Goal>();
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
        {
            if (!Goals.TryParseHorizon(r.GetString(2), out var horizon))
            {
                throw new InvalidOperationException($"Hedef ufku tanınmıyor: {r.GetString(2)}.");
            }
            goals.Add(new Goal(Guid.Parse(r.GetString(0)), r.GetString(1), horizon, FromMs(r.GetInt64(3)),
                r.IsDBNull(4) ? null : FromMs(r.GetInt64(4))));
        }
        return goals;
    }

    private async Task<SqliteConnection> OpenAsync(CancellationToken ct)
    {
        var conn = new SqliteConnection(_connectionString);
        await conn.OpenAsync(ct);
        return conn;
    }

    private static DateTimeOffset FromMs(long ms) => DateTimeOffset.FromUnixTimeMilliseconds(ms);

    private static string Key(Guid id) => id.ToString("D");
}
