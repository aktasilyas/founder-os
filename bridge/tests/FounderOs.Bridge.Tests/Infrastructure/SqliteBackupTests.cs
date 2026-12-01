using System.Diagnostics;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class SqliteBackupTests
{
    private static readonly string[] Tables = ["projects", "jobs", "features", "goals", "events"];

    [Fact]
    public void Backup_includes_committed_wal_rows_but_excludes_uncommitted_rows_and_preserves_v5()
    {
        using var source = new TempDb();
        using var destination = new TempDir("wal backup");
        MigrationTests.CreatePopulatedV5(source);
        using var writer = source.OpenRaw();
        Execute(writer, "PRAGMA journal_mode=WAL; PRAGMA wal_autocheckpoint=0; PRAGMA wal_checkpoint(TRUNCATE)");
        Execute(writer, """
            INSERT INTO projects (id, name, idea, created_at) VALUES ('canary', 'Canary', 'Committed', 100);
            INSERT INTO jobs (id, project_id, stage, input, status, created_at, updated_at)
                VALUES ('canary-job', 'canary', 'research', 'Committed', 'queued', 100, 100);
            INSERT INTO events VALUES ('canary-job', 1, 100, 'test', 'status', 'Committed');
            """);
        Assert.True(new FileInfo(source.Path + "-wal").Length > 32);
        var expected = Snapshot(writer, 5);
        using var pending = writer.BeginTransaction();
        Execute(writer, "INSERT INTO projects (id, name, idea, created_at) VALUES ('pending', 'Pending', 'Uncommitted', 100)", pending);

        var path = destination.Combine("backup.db");
        var result = new SqliteBackup().Backup(source.Path, path);

        Assert.Equal(BackupStatus.Success, result.Status);
        Assert.Equal(5, result.UserVersion);
        Assert.Equal(3, result.RowCounts["projects"]);
        Assert.Equal(3, result.RowCounts["jobs"]);
        Assert.Equal(4, result.RowCounts["events"]);
        AssertOnly(destination, path);
        using var clean = StandaloneCopy(path);
        using var copy = Open(clean.Combine("standalone.db"), SqliteOpenMode.ReadOnly);
        Assert.Equal(expected, Snapshot(copy, 5));
        Assert.Equal(1L, Scalar(copy, "SELECT count(*) FROM events WHERE job_id='canary-job'"));
        Assert.Equal(0L, Scalar(copy, "SELECT count(*) FROM projects WHERE id='pending'"));
        Assert.Equal(5L, Scalar(writer, "PRAGMA user_version", pending));
        Assert.Equal(0L, Scalar(writer, "SELECT count(*) FROM pragma_table_info('projects') WHERE name='source_idea_id'", pending));
        pending.Rollback();
    }

    [Fact]
    public void Backup_of_closed_wal_source_leaves_sqlite_sidecars_but_preserves_source_bytes()
    {
        using var fixture = new TempDb();
        using var source = new TempDir("closed wal source");
        using var destination = new TempDir("closed wal backup");
        MigrationTests.CreatePopulatedV5(fixture);
        var input = source.Combine("source.db");
        File.Copy(fixture.Path, input);
        string[] expected;
        using (var writer = Open(input, SqliteOpenMode.ReadWrite))
        {
            Assert.Equal("wal", Scalar(writer, "PRAGMA journal_mode = WAL"));
            expected = Snapshot(writer, 5);
        }
        AssertOnly(source, input);
        var bytes = File.ReadAllBytes(input);
        var target = destination.Combine("backup.db");

        var result = new SqliteBackup().Backup(input, target);

        Assert.Equal(BackupStatus.Success, result.Status);
        // Salt okunur SQLite bağlantısı yan dosyaları oluşturur ve kapanırken silmez.
        AssertOnly(source, input, input + "-wal", input + "-shm");
        Assert.Equal(0, new FileInfo(input + "-wal").Length);
        Assert.Equal(bytes, File.ReadAllBytes(input));
        AssertOnly(destination, target);
        using var backup = Open(target, SqliteOpenMode.ReadOnly);
        Assert.Equal(5L, Scalar(backup, "PRAGMA user_version"));
        Assert.Equal(expected, Snapshot(backup, 5));
    }

    [Theory]
    [InlineData(false, "")]
    [InlineData(false, "-wal")]
    [InlineData(false, "-shm")]
    [InlineData(true, "")]
    [InlineData(true, "-wal")]
    [InlineData(true, "-shm")]
    [InlineData(false, "-journal")]
    [InlineData(true, "-journal")]
    public void Existing_destination_or_sidecar_is_preserved(bool restore, string suffix)
    {
        using var source = new TempDb();
        using var destination = new TempDir("existing");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        byte[] bytes = [0, 56, 255, 21];
        File.WriteAllBytes(target + suffix, bytes);

        Assert.Equal(BackupStatus.DestinationExists, Run(new(), restore, source.Path, target));
        Assert.Equal(bytes, File.ReadAllBytes(target + suffix));
        AssertOnly(destination, target + suffix);
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Same_full_path_is_rejected(bool restore)
    {
        using var source = new TempDb();
        MigrationTests.CreatePopulatedV5(source);
        var path = Path.Combine(Path.GetDirectoryName(source.Path)!, ".", Path.GetFileName(source.Path));
        if (OperatingSystem.IsWindows())
        {
            path = path.ToUpperInvariant();
        }
        var bytes = File.ReadAllBytes(source.Path);

        Assert.Equal(BackupStatus.SameFile, Run(new(), restore, source.Path, path));
        Assert.Equal(bytes, File.ReadAllBytes(source.Path));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Concurrent_calls_publish_exactly_one_complete_copy(bool restore)
    {
        using var source = new TempDb();
        using var destination = new TempDir("concurrent");
        using var ready = new Barrier(2);
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        var copier = new SqliteBackup(beforePublish: () => Assert.True(ready.SignalAndWait(TimeSpan.FromSeconds(15))));
        var calls = Enumerable.Range(0, 2)
            .Select(_ => Task.Factory.StartNew(() => Run(copier, restore, source.Path, target),
                CancellationToken.None, TaskCreationOptions.LongRunning, TaskScheduler.Default))
            .ToArray();

        Assert.Equal(new[] { BackupStatus.Success, BackupStatus.DestinationExists }.Order(), (await Task.WhenAll(calls)).Order());
        AssertOnly(destination, target);
        using var clean = StandaloneCopy(target);
        using var published = Open(clean.Combine("standalone.db"), SqliteOpenMode.ReadOnly);
        Assert.Equal("ok", Scalar(published, "PRAGMA integrity_check"));
        Assert.Equal(restore ? 6L : 5L, Scalar(published, "PRAGMA user_version"));
        Assert.Equal(3L, Scalar(published, "SELECT count(*) FROM events"));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Late_external_wal_is_preserved_and_own_output_is_rolled_back(bool restore)
    {
        using var source = new TempDb();
        using var destination = new TempDir("late wal");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        byte[] external = [82, 4, 14];
        var copier = new SqliteBackup(beforePublish: () => File.WriteAllBytes(target + "-wal", external));

        Assert.Equal(BackupStatus.UnsafePath, Run(copier, restore, source.Path, target));
        Assert.Equal(external, File.ReadAllBytes(target + "-wal"));
        AssertOnly(destination, target + "-wal");
    }

    [Theory]
    [InlineData(false, false)]
    [InlineData(false, true)]
    [InlineData(true, false)]
    [InlineData(true, true)]
    public void Journal_appearing_around_publish_is_preserved_and_own_output_is_rolled_back(bool restore, bool afterPublish)
    {
        using var source = new TempDb();
        using var destination = new TempDir("late journal");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        byte[] external = [217, 213, 5, 249];
        void Appear() => File.WriteAllBytes(target + "-journal", external);
        var copier = afterPublish ? new SqliteBackup(afterPublish: Appear) : new SqliteBackup(beforePublish: Appear);

        Assert.Equal(BackupStatus.UnsafePath, Run(copier, restore, source.Path, target));
        Assert.Equal(external, File.ReadAllBytes(target + "-journal"));
        AssertOnly(destination, target + "-journal");
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Stale_hot_journal_at_destination_is_rejected_and_never_applied(bool restore)
    {
        using var source = new TempDb();
        using var old = new TempDir("old database");
        using var destination = new TempDir("hot journal");
        MigrationTests.CreatePopulatedV5(source);
        var oldDb = old.Combine("old.db");
        var target = destination.Combine("target.db");
        var crashed = old.Combine("crashed.db");

        // Eski veritabanı geri alma günlüğü kipinde. Küçük önbellek, commit'ten önce sayfaları ana dosyaya yazdırır.
        using (var writer = Open(oldDb, SqliteOpenMode.ReadWriteCreate))
        {
            Execute(writer, """
                PRAGMA journal_mode=DELETE; PRAGMA cache_size=1;
                CREATE TABLE filler (v BLOB);
                WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 64)
                INSERT INTO filler SELECT randomblob(2000) FROM n;
                """);
            using var interrupted = writer.BeginTransaction();
            Execute(writer, "UPDATE filler SET v = zeroblob(2000)", interrupted);
            // Süreç bu anda kesilmiş gibi: ana dosya ve günlük olduğu gibi kopyalanır.
            File.WriteAllBytes(crashed, ReadShared(oldDb));
            File.WriteAllBytes(crashed + "-journal", ReadShared(oldDb + "-journal"));
            File.WriteAllBytes(target + "-journal", ReadShared(oldDb + "-journal"));
            interrupted.Rollback();
        }
        var journal = File.ReadAllBytes(target + "-journal");
        Assert.Equal(new byte[] { 0xd9, 0xd5, 0x05, 0xf9, 0x20, 0xa1, 0x63, 0xd7 }, journal[..8]);

        // Günlük gerçekten sıcak: yanındaki dosya ilk açılışta geri alınır.
        using (var replay = Open(crashed, SqliteOpenMode.ReadWrite))
        {
            Assert.Equal(0L, Scalar(replay, "SELECT count(*) FROM filler WHERE v = zeroblob(2000)"));
            Assert.Equal(64L, Scalar(replay, "SELECT count(*) FROM filler"));
        }
        Assert.False(File.Exists(crashed + "-journal"));

        Assert.Equal(BackupStatus.DestinationExists, Run(new(), restore, source.Path, target));
        Assert.Equal(journal, File.ReadAllBytes(target + "-journal"));
        AssertOnly(destination, target + "-journal");
    }

    [Fact]
    public void Unknown_published_file_is_not_deleted()
    {
        using var source = new TempDb();
        using var destination = new TempDir("replaced output");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        var moved = destination.Combine("moved.db");
        byte[] external = [37, 54, 17];
        var copier = new SqliteBackup(afterPublish: () =>
        {
            File.Move(target, moved);
            // Başka bir inode/dosya kimliği, aynı baytlar ve zamanlar.
            File.Copy(moved, target);
            File.SetCreationTimeUtc(target, File.GetCreationTimeUtc(moved));
            File.SetLastWriteTimeUtc(target, File.GetLastWriteTimeUtc(moved));
            File.WriteAllBytes(target + "-shm", external);
        });

        Assert.Equal(BackupStatus.UnsafePath, copier.Backup(source.Path, target).Status);
        Assert.Equal(File.ReadAllBytes(moved), File.ReadAllBytes(target));
        Assert.Equal(external, File.ReadAllBytes(target + "-shm"));
        AssertOnly(destination, moved, target, target + "-shm");
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Externally_modified_output_is_not_deleted(bool restore)
    {
        using var source = new TempDb();
        using var destination = new TempDir("modified output");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        byte[] external = [37, 54, 17];
        var copier = new SqliteBackup(afterPublish: () => File.WriteAllBytes(target, external));

        Assert.Equal(BackupStatus.UnsafePath, Run(copier, restore, source.Path, target));
        Assert.Equal(external, File.ReadAllBytes(target));
        AssertOnly(destination, target);
    }

    [Fact]
    public void Linked_ancestor_is_rejected_for_both_destination_and_source()
    {
        using var source = new TempDb();
        using var directory = new TempDir("linked");
        MigrationTests.CreatePopulatedV5(source);
        var real = directory.Combine("real");
        Directory.CreateDirectory(Path.Combine(real, "nested"));
        var input = Path.Combine(real, "nested", "input.db");
        File.Copy(source.Path, input);
        var alias = directory.Combine("alias");
        if (OperatingSystem.IsWindows())
        {
            using var junction = Process.Start(new ProcessStartInfo("cmd.exe")
            {
                Arguments = $"/d /c mklink /J \"{alias}\" \"{real}\"",
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                CreateNoWindow = true,
            })!;
            Assert.True(junction.WaitForExit(5000));
            Assert.True(junction.ExitCode == 0, junction.StandardError.ReadToEnd());
        }
        else
        {
            Directory.CreateSymbolicLink(alias, real);
        }

        try
        {
            Assert.True(File.GetAttributes(alias).HasFlag(FileAttributes.ReparsePoint));
            var copier = new SqliteBackup();
            Assert.Equal(BackupStatus.UnsafePath, copier.Backup(source.Path, Path.Combine(alias, "nested", "out.db")).Status);
            Assert.Equal(BackupStatus.UnsafePath, copier.Restore(Path.Combine(alias, "nested", "input.db"), directory.Combine("out.db")).Status);
            AssertOnly(directory, real, alias);
            Assert.Equal(new[] { input }, Directory.EnumerateFiles(real, "*", SearchOption.AllDirectories));
        }
        finally
        {
            Directory.Delete(alias);
        }
    }

    [Fact]
    public void Io_failure_detail_names_exception_type_and_hresult_without_message()
    {
        Assert.Equal("FileNotFoundException 0x80070002", SqliteBackup.Describe(new FileNotFoundException("gizli/yol.db")));
        Assert.Equal("SqliteException 0x80004005 sqlite=14", SqliteBackup.Describe(new SqliteException("gizli/yol.db", 14)));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public void Failure_detail_omits_path_from_exception_message(bool restore)
    {
        using var source = new TempDir("diagnostic source");
        using var destination = new TempDir("diagnostic target");
        var input = source.Combine("input.db");
        CopyV4Fixture(input);
        CreateReleasedStore(input);
        var target = destination.Combine("target.db");
        var copier = new SqliteBackup(beforePublish: () => throw new FileNotFoundException(target));

        var (status, failure) = RunWithFailure(copier, restore, input, target);

        Assert.Equal(BackupStatus.IoFailed, status);
        AssertOnly(destination);
        Assert.Equal("IoError Publication FileNotFoundException 0x80070002", failure);
    }

    [Theory]
    [InlineData(false, "bad-fk", "ForeignKeyCheckRejected SourceInspection")]
    [InlineData(true, "bad-fk", "ForeignKeyCheckRejected SourceInspection")]
    [InlineData(false, "bad-header", "SqliteDatabaseError SourceInspection SqliteException 0x80004005 sqlite=26")]
    [InlineData(true, "bad-header", "SqliteDatabaseError SourceInspection SqliteException 0x80004005 sqlite=26")]
    [InlineData(false, "truncated", "SqliteDatabaseError SourceInspection SqliteException 0x80004005 sqlite=11")]
    [InlineData(true, "truncated", "SqliteDatabaseError SourceInspection SqliteException 0x80004005 sqlite=11")]
    [InlineData(false, "duplicate-v5-column", "MigrationFailed Migration SqliteException 0x80004005 sqlite=1")]
    [InlineData(true, "duplicate-v5-column", "MigrationFailed Migration SqliteException 0x80004005 sqlite=1")]
    public void Integrity_failure_reports_its_cause_without_publishing(bool restore, string variant, string expected)
    {
        using var source = new TempDir("invalid source");
        using var destination = new TempDir("invalid target");
        var input = source.Combine("input.db");
        PrepareInvalidSource(input, variant);
        var before = File.ReadAllBytes(input);

        var (status, failure) = RunWithFailure(new(), restore, input, destination.Combine("target.db"));

        Assert.Equal(BackupStatus.IntegrityFailed, status);
        AssertOnly(destination);
        Assert.Equal(before, File.ReadAllBytes(input));
        Assert.Equal(expected, failure);
    }

    [Theory]
    [InlineData("missing", nameof(BackupStatus.SourceMissing))]
    [InlineData("empty", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("unrelated", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("fake-version", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("newer", nameof(BackupStatus.NewerSchema))]
    [InlineData("v4", nameof(BackupStatus.UnsupportedSchema))]
    [InlineData("missing-column", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("fake-column", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("generated-column", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("missing-trigger", nameof(BackupStatus.NotBridgeDatabase))]
    [InlineData("inert-trigger", nameof(BackupStatus.NotBridgeDatabase))]
    public void Invalid_inputs_leave_no_output(string variant, string expected)
    {
        using var source = new TempDir("invalid source");
        using var destination = new TempDir("invalid");
        var input = source.Combine("input.db");
        PrepareInvalidSource(input, variant);
        var target = destination.Combine("target.db");

        var backup = new SqliteBackup().Backup(input, target);
        Assert.True(expected == backup.Status.ToString(), $"yedek: {backup.Status} {backup.Failure}");
        var restore = new SqliteBackup().Restore(input, target);
        Assert.True(expected == restore.Status.ToString(), $"geri yükleme: {restore.Status} {restore.Failure}");
        Assert.Equal(variant != "missing", File.Exists(input));
        Assert.Empty(Directory.EnumerateFileSystemEntries(destination.Path));
    }

    [Theory]
    [InlineData(5)]
    [InlineData(6)]
    public async Task Published_restore_opens_alone_as_v6_and_keeps_all_rows_and_keys(int sourceVersion)
    {
        using var source = new TempDb();
        using var destination = new TempDir("restore");
        MigrationTests.CreatePopulatedV5(source);
        if (sourceVersion == 6)
        {
            CreateReleasedStore(source.Path);
            using var edited = source.OpenRaw();
            Execute(edited, "UPDATE projects SET source_idea_id='idea-123' WHERE id='kafe-defteri'");
        }
        string[] expected;
        using (var input = source.OpenRaw())
        {
            expected = Snapshot(input, sourceVersion);
        }

        var backup = destination.Combine("backup.db");
        var target = destination.Combine("restored.db");
        var copier = new SqliteBackup();
        var backedUp = copier.Backup(source.Path, backup);
        Assert.Equal(BackupStatus.Success, backedUp.Status);
        Assert.Equal(sourceVersion, backedUp.UserVersion);
        var restored = copier.Restore(backup, target);

        Assert.Equal(BackupStatus.Success, restored.Status);
        Assert.Equal(6, restored.UserVersion);
        Assert.Equal(Tables.Select(table => backedUp.RowCounts[table]), Tables.Select(table => restored.RowCounts[table]));
        AssertOnly(destination, backup, target);
        using (var clean = StandaloneCopy(target))
        {
            var cleanPath = clean.Combine("standalone.db");
            using var published = Open(cleanPath, SqliteOpenMode.ReadOnly);
            Assert.Equal(expected, Snapshot(published, sourceVersion));
            Assert.Equal(6L, Scalar(published, "PRAGMA user_version"));
            Assert.Equal(sourceVersion == 6 ? "idea-123" : DBNull.Value,
                Scalar(published, "SELECT source_idea_id FROM projects WHERE id='kafe-defteri'"));
            using var writable = Open(cleanPath, SqliteOpenMode.ReadWrite);
            foreach (var sql in new[] { "UPDATE events SET text='changed'", "DELETE FROM events" })
            {
                var error = Assert.Throws<SqliteException>(() => Execute(writable, sql));
                Assert.Equal(1811, error.SqliteExtendedErrorCode);
            }
        }
        var store = new SqliteJobStore(target, source.Clock);
        store.Initialize();
        var project = await store.GetProjectAsync("kafe-defteri", CancellationToken.None);
        Assert.Equal(sourceVersion == 6 ? "idea-123" : null, project?.SourceIdeaId);
        Assert.Equal(2, (await store.ListAsync("kafe-defteri", CancellationToken.None)).Count);
        Assert.Equal(3, (await store.ReadProjectEventsAsync("kafe-defteri", 0, CancellationToken.None)).Count);
        using var original = source.OpenRaw();
        using var preserved = Open(backup, SqliteOpenMode.ReadOnly);
        Assert.Equal((long)sourceVersion, Scalar(original, "PRAGMA user_version"));
        Assert.Equal((long)sourceVersion, Scalar(preserved, "PRAGMA user_version"));
        Assert.Equal(expected, Snapshot(original, sourceVersion));
        Assert.Equal(expected, Snapshot(preserved, sourceVersion));
        SqliteConnection.ClearAllPools();
    }

    [Fact]
    public void Busy_checkpoint_stops_restore_without_publishing()
    {
        using var source = new TempDb();
        using var destination = new TempDir("busy checkpoint");
        MigrationTests.CreatePopulatedV5(source);
        var target = destination.Combine("target.db");
        var copier = new SqliteBackup(beforeCheckpoint: temporaryPath =>
        {
            var reader = Open(temporaryPath, SqliteOpenMode.ReadOnly);
            Execute(reader, "BEGIN");
            Assert.Equal(6L, Scalar(reader, "PRAGMA user_version"));
            return reader;
        });

        Assert.Equal(BackupStatus.CheckpointFailed, copier.Restore(source.Path, target).Status);
        Assert.Empty(Directory.EnumerateFileSystemEntries(destination.Path));
    }

    [Theory]
    [InlineData(5)]
    [InlineData(6)]
    public void Required_columns_are_bound_to_the_supported_schemas(int version)
    {
        using var source = new TempDb();
        MigrationTests.CreatePopulatedV5(source);
        if (version == 6)
        {
            CreateReleasedStore(source.Path);
        }
        using var schema = source.OpenRaw();

        Assert.Equal(Tables.Order(), SqliteBackup.RequiredColumns.Keys.Order());
        foreach (var table in Tables)
        {
            using var query = schema.CreateCommand();
            query.CommandText = $"SELECT name, type FROM pragma_table_xinfo('{table}') ORDER BY cid";
            using var columns = query.ExecuteReader();
            var actual = new List<string>();
            while (columns.Read())
            {
                actual.Add($"{columns.GetString(0)} {columns.GetString(1)}");
            }
            Assert.Equal(SqliteBackup.ColumnsFor(table, version), actual);
        }
    }

    // Depo bağlantısı havuzda kalırsa paralel bir testin ClearAllPools çağrısı onu yedek sırasında kapatır.
    // Son kapanışta SQLite -wal/-shm dosyalarını siler ve yedekleyici yan dosyayı denetimin ortasında kaybeder.
    // Bu yüzden fikstür kurulduktan sonra yalnız bu dosyanın havuzu hemen boşaltılır.
    private static void CreateReleasedStore(string path)
    {
        new SqliteJobStore(path, FixedClock.Default()).Initialize();
        using var pooled = new SqliteConnection(new SqliteConnectionStringBuilder
        {
            DataSource = path,
            ForeignKeys = true,
            DefaultTimeout = 30,
        }.ToString());
        SqliteConnection.ClearPool(pooled);
        Assert.False(File.Exists(path + "-wal"));
        Assert.False(File.Exists(path + "-shm"));
    }

    private static void CopyV4Fixture(string path) =>
        File.Copy(Path.Combine(AppContext.BaseDirectory, "Fixtures", "bridge-v4.db"), path);

    private static void PrepareInvalidSource(string path, string variant)
    {
        switch (variant)
        {
            case "missing":
                return;
            case "bad-header":
                File.WriteAllBytes(path, Enumerable.Repeat((byte)0x48, 512).ToArray());
                return;
            case "empty":
                using (Open(path, SqliteOpenMode.ReadWriteCreate))
                {
                }
                return;
            case "unrelated":
            case "fake-version":
                using (var unrelated = Open(path, SqliteOpenMode.ReadWriteCreate))
                {
                    Execute(unrelated, "CREATE TABLE other (id TEXT)" + (variant == "fake-version" ? "; PRAGMA user_version=6" : ""));
                }
                return;
            case "v4":
                CopyV4Fixture(path);
                return;
            case "truncated":
                CopyV4Fixture(path);
                using (var file = File.OpenWrite(path))
                {
                    file.SetLength(file.Length / 2 + 17);
                }
                return;
        }

        CopyV4Fixture(path);
        CreateReleasedStore(path);
        using var conn = Open(path, SqliteOpenMode.ReadWrite);
        Assert.Equal("delete", Scalar(conn, "PRAGMA journal_mode = DELETE"));
        Execute(conn, variant switch
        {
            "newer" => $"PRAGMA user_version={Migrations.CurrentVersion + 1}",
            "missing-column" => "ALTER TABLE projects DROP COLUMN source_idea_id",
            "fake-column" => "ALTER TABLE projects RENAME COLUMN source_idea_id TO impostor",
            "generated-column" => """
                ALTER TABLE projects DROP COLUMN source_idea_id;
                ALTER TABLE projects ADD COLUMN source_idea_id TEXT GENERATED ALWAYS AS ('fake') VIRTUAL
                """,
            "missing-trigger" => "DROP TRIGGER events_no_update",
            "inert-trigger" => """
                DROP TRIGGER events_no_delete;
                CREATE TRIGGER events_no_delete BEFORE DELETE ON events WHEN 0
                BEGIN SELECT RAISE(ABORT, 'events are append-only'); END;
                """,
            "bad-fk" => "PRAGMA foreign_keys=OFF; INSERT INTO events VALUES ('missing',1,100,'test','status','orphan')",
            // v6'nın v5'ten tek farkı bu sütun. Sürümü 5'e çekmek v5 → v6 işlemini tekrar denetir.
            "duplicate-v5-column" => "PRAGMA user_version=5",
            _ => throw new ArgumentOutOfRangeException(nameof(variant)),
        });
    }

    private static BackupStatus Run(SqliteBackup copier, bool restore, string source, string target) =>
        restore ? copier.Restore(source, target).Status : copier.Backup(source, target).Status;

    private static (BackupStatus Status, string? Failure) RunWithFailure(
        SqliteBackup copier, bool restore, string source, string target)
    {
        if (restore)
        {
            var result = copier.Restore(source, target);
            return (result.Status, result.Failure);
        }

        var backup = copier.Backup(source, target);
        return (backup.Status, backup.Failure);
    }

    private static string[] Snapshot(SqliteConnection conn, int version)
    {
        Assert.Equal("ok", Scalar(conn, "PRAGMA integrity_check"));
        using var query = conn.CreateCommand();
        query.CommandText = "PRAGMA foreign_key_check";
        using (var foreignKeys = query.ExecuteReader())
        {
            Assert.False(foreignKeys.Read());
        }
        var rows = new List<string>();
        foreach (var table in Tables)
        {
            var columns = table == "projects" && version == 5 ? "id,name,idea,created_at,archived_at" : "*";
            query.CommandText = $"SELECT rowid,{columns} FROM {table} ORDER BY rowid";
            using var reader = query.ExecuteReader();
            while (reader.Read())
            {
                var values = new object[reader.FieldCount];
                reader.GetValues(values);
                rows.Add(System.Text.Json.JsonSerializer.Serialize(values.Select(value => value is DBNull ? null : value)));
            }
        }
        return rows.ToArray();
    }

    // SQLite dosyayı yazma erişimiyle açık tutarken Windows yalnız okumayı paylaşan bir açılışı reddeder.
    private static byte[] ReadShared(string path)
    {
        using var stream = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
        using var copy = new MemoryStream();
        stream.CopyTo(copy);
        return copy.ToArray();
    }

    private static TempDir StandaloneCopy(string path)
    {
        var clean = new TempDir("standalone");
        var copy = clean.Combine("standalone.db");
        File.Copy(path, copy);
        AssertOnly(clean, copy);
        return clean;
    }

    private static SqliteConnection Open(string path, SqliteOpenMode mode)
    {
        var conn = new SqliteConnection(new SqliteConnectionStringBuilder { DataSource = path, Mode = mode, Pooling = false }.ToString());
        conn.Open();
        return conn;
    }

    private static object? Scalar(SqliteConnection conn, string sql, SqliteTransaction? transaction = null)
    {
        using var cmd = conn.CreateCommand();
        cmd.Transaction = transaction;
        cmd.CommandText = sql;
        return cmd.ExecuteScalar();
    }

    private static void Execute(SqliteConnection conn, string sql, SqliteTransaction? transaction = null)
    {
        using var cmd = conn.CreateCommand();
        cmd.Transaction = transaction;
        cmd.CommandText = sql;
        cmd.ExecuteNonQuery();
    }

    private static void AssertOnly(TempDir directory, params string[] paths) =>
        Assert.Equal(paths.Order(), Directory.EnumerateFileSystemEntries(directory.Path).Order());
}
