using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Şema sürümü <c>PRAGMA user_version</c> ile tutulur. K1 (v1) sürüm yazmadı: <c>user_version = 0</c> ve <c>jobs</c> tablosu
/// varsa veritabanı v1 sayılır; v1 → v2 → v3 → v4 → v5 → v6 sırayla tek transaction'da uygulanır. Boş veritabanı doğrudan güncel sürümle
/// kurulur. Güncel sürümde hiçbir şey yazılmaz.
/// </summary>
internal static class Migrations
{
    public const int CurrentVersion = 6;

    private const string V1ToV2 = """
        CREATE TABLE projects (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            idea TEXT NOT NULL,
            created_at INTEGER NOT NULL
        );

        CREATE INDEX projects_created ON projects (created_at);

        -- Her farklı project_id için bir proje: ad = kimlik, fikir ve zaman = projenin ilk işi.
        INSERT INTO projects (id, name, idea, created_at)
        SELECT j.project_id, j.project_id, j.input, j.created_at
        FROM jobs j
        WHERE j.rowid = (SELECT f.rowid FROM jobs f WHERE f.project_id = j.project_id ORDER BY f.created_at, f.rowid LIMIT 1);

        CREATE TABLE jobs_v2 (
            id TEXT PRIMARY KEY,
            project_id TEXT NOT NULL REFERENCES projects (id),
            stage TEXT NOT NULL CHECK (stage IN ('research', 'scope', 'develop', 'review', 'merge')),
            input TEXT NOT NULL,
            status TEXT NOT NULL CHECK (status IN ('queued', 'running', 'waitingGate', 'approved', 'rejected', 'failed', 'cancelled', 'done')),
            session_id TEXT,
            result TEXT,
            error TEXT,
            decision_note TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        -- rowid de taşınır: aynı zamanlı işlerin sırası (created_at, rowid) korunur.
        INSERT INTO jobs_v2 (rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at)
        SELECT rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at
        FROM jobs;

        DROP TABLE jobs;
        ALTER TABLE jobs_v2 RENAME TO jobs;

        CREATE INDEX jobs_project_created ON jobs (project_id, created_at);
        CREATE INDEX jobs_status_created ON jobs (status, created_at);
        """;

    // v3: `verify` aşaması (CHECK değişir, tablo yeniden kurulur) ve projeyi arşivleme sütunu.
    private const string V2ToV3 = """
        ALTER TABLE projects ADD COLUMN archived_at INTEGER;

        CREATE TABLE jobs_v3 (
            id TEXT PRIMARY KEY,
            project_id TEXT NOT NULL REFERENCES projects (id),
            stage TEXT NOT NULL CHECK (stage IN ('research', 'scope', 'develop', 'verify', 'review', 'merge')),
            input TEXT NOT NULL,
            status TEXT NOT NULL CHECK (status IN ('queued', 'running', 'waitingGate', 'approved', 'rejected', 'failed', 'cancelled', 'done')),
            session_id TEXT,
            result TEXT,
            error TEXT,
            decision_note TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        INSERT INTO jobs_v3 (rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at)
        SELECT rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at
        FROM jobs;

        DROP TABLE jobs;
        ALTER TABLE jobs_v3 RENAME TO jobs;

        CREATE INDEX jobs_project_created ON jobs (project_id, created_at);
        CREATE INDEX jobs_status_created ON jobs (status, created_at);
        """;

    // v4: `plan` ve `spec` aşamaları, `revised` durumu, işe yeni sütunlar (tablo yeniden kurulur) ve yol haritası tablosu.
    // Mevcut `develop` işlerinin dalı, K4'ün kullandığı adla doldurulur.
    private const string V3ToV4 = """
        CREATE TABLE jobs_v4 (
            id TEXT PRIMARY KEY,
            project_id TEXT NOT NULL REFERENCES projects (id),
            stage TEXT NOT NULL CHECK (stage IN ('research', 'scope', 'plan', 'spec', 'develop', 'verify', 'review', 'merge')),
            input TEXT NOT NULL,
            status TEXT NOT NULL CHECK (status IN ('queued', 'running', 'waitingGate', 'approved', 'rejected', 'revised', 'failed', 'cancelled', 'done')),
            session_id TEXT,
            result TEXT,
            error TEXT,
            decision_note TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            feature_seq INTEGER,
            reason TEXT NOT NULL DEFAULT 'initial' CHECK (reason IN ('initial', 'verifyFix', 'reviewFix', 'userFix', 'revise')),
            note TEXT,
            branch TEXT,
            model TEXT,
            usage TEXT,
            quality TEXT
        );

        INSERT INTO jobs_v4 (rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at, branch)
        SELECT rowid, id, project_id, stage, input, status, session_id, result, error, decision_note, created_at, updated_at,
               CASE WHEN stage = 'develop' THEN 'ozellik/' || substr(id, 1, 8) END
        FROM jobs;

        DROP TABLE jobs;
        ALTER TABLE jobs_v4 RENAME TO jobs;

        CREATE INDEX jobs_project_created ON jobs (project_id, created_at);
        CREATE INDEX jobs_status_created ON jobs (status, created_at);

        CREATE TABLE features (
            project_id TEXT NOT NULL REFERENCES projects (id),
            seq INTEGER NOT NULL,
            kind TEXT NOT NULL CHECK (kind IN ('feature', 'fix', 'request')),
            title TEXT NOT NULL,
            summary TEXT NOT NULL,
            ref_seq INTEGER,
            created_at INTEGER NOT NULL,
            dropped_at INTEGER,
            PRIMARY KEY (project_id, seq)
        );
        """;

    // v5: kurucunun hedefleri (F1-1). Mevcut tablolara dokunulmaz.
    private const string V4ToV5 = """
        CREATE TABLE goals (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            horizon TEXT NOT NULL CHECK (horizon IN ('day', 'week', 'month', 'quarter')),
            created_at INTEGER NOT NULL,
            archived_at INTEGER
        );

        CREATE INDEX goals_active ON goals (archived_at, horizon, created_at);
        """;

    private const string V5ToV6 = "ALTER TABLE projects ADD COLUMN source_idea_id TEXT;";

    public static void Apply(SqliteConnection conn, string freshSchema)
    {
        // journal_mode transaction içinde değiştirilemez.
        Execute(conn, null, "PRAGMA journal_mode = WAL");

        var version = Convert.ToInt32(Scalar(conn, null, "PRAGMA user_version"));
        if (version is not (0 or 2 or 3 or 4 or 5 or CurrentVersion))
        {
            throw new InvalidOperationException(
                version > CurrentVersion
                    ? $"Veritabanı şema sürümü {version}, bu köprü en çok {CurrentVersion} sürümünü tanıyor."
                    : $"Veritabanı şema sürümü {version} tanınmıyor.");
        }
        if (version == CurrentVersion)
        {
            return;
        }

        var hasJobs = Convert.ToInt64(Scalar(conn, null,
            "SELECT count(*) FROM sqlite_master WHERE type = 'table' AND name = 'jobs'")) > 0;

        // Tablo yeniden kurulurken yabancı anahtarlar kapalı olmalı; PRAGMA transaction içinde etkisizdir.
        Execute(conn, null, "PRAGMA foreign_keys = OFF");
        try
        {
            using var tx = conn.BeginTransaction();
            if (version == 0 && !hasJobs)
            {
                Execute(conn, tx, freshSchema);
            }
            else
            {
                if (version == 0)
                {
                    Execute(conn, tx, V1ToV2);
                }
                if (version < 3)
                {
                    Execute(conn, tx, V2ToV3);
                }
                if (version < 4)
                {
                    Execute(conn, tx, V3ToV4);
                }
                if (version < 5)
                {
                    Execute(conn, tx, V4ToV5);
                }
            }
            // Gömülü başlangıç şeması v5'tir; taze ve mevcut veritabanları aynı sütunu burada alır.
            Execute(conn, tx, V5ToV6);
            using (var check = conn.CreateCommand())
            {
                check.Transaction = tx;
                check.CommandText = "PRAGMA foreign_key_check";
                using var r = check.ExecuteReader();
                if (r.Read())
                {
                    throw new InvalidOperationException($"Şema geçişi yabancı anahtar denetiminden geçmedi: {r.GetString(0)}.");
                }
            }
            Execute(conn, tx, $"PRAGMA user_version = {CurrentVersion}");
            tx.Commit();
        }
        finally
        {
            Execute(conn, null, "PRAGMA foreign_keys = ON");
        }
    }

    private static void Execute(SqliteConnection conn, SqliteTransaction? tx, string sql)
    {
        using var cmd = conn.CreateCommand();
        cmd.Transaction = tx;
        cmd.CommandText = sql;
        cmd.ExecuteNonQuery();
    }

    private static object? Scalar(SqliteConnection conn, SqliteTransaction? tx, string sql)
    {
        using var cmd = conn.CreateCommand();
        cmd.Transaction = tx;
        cmd.CommandText = sql;
        return cmd.ExecuteScalar();
    }
}
