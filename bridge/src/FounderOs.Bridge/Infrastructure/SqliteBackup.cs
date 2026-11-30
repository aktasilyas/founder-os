using System.Runtime.InteropServices;
using System.Text;
using FounderOs.Bridge.Application;
using Microsoft.Data.Sqlite;
using Microsoft.Win32.SafeHandles;

namespace FounderOs.Bridge.Infrastructure;

internal enum BackupStatus
{
    Success,
    SourceMissing,
    SameFile,
    UnsafePath,
    DestinationExists,
    UnsupportedSchema,
    NewerSchema,
    NotBridgeDatabase,
    IntegrityFailed,
    CheckpointFailed,
    IoFailed,
}

internal sealed record BackupResult(BackupStatus Status, int? UserVersion, IReadOnlyDictionary<string, long> RowCounts)
{
    /// <summary>Sabit neden ve aşama ile varsa redakte istisna türü ve kodları.</summary>
    public string? Failure { get; init; }
}

internal sealed record RestoreResult(BackupStatus Status, int? UserVersion, IReadOnlyDictionary<string, long> RowCounts)
{
    /// <summary>Sabit neden ve aşama ile varsa redakte istisna türü ve kodları.</summary>
    public string? Failure { get; init; }
}

internal sealed class SqliteBackup(
    Action? beforePublish = null, Action? afterPublish = null, Func<string, IDisposable>? beforeCheckpoint = null)
{
    // v5 sütunları. v6'da projects sonuna source_idea_id eklenir (Schema.sql, Migrations.cs).
    internal static IReadOnlyDictionary<string, string[]> RequiredColumns { get; } = new Dictionary<string, string[]>
    {
        ["projects"] = ["id TEXT", "name TEXT", "idea TEXT", "created_at INTEGER", "archived_at INTEGER"],
        ["jobs"] =
        [
            "id TEXT", "project_id TEXT", "stage TEXT", "input TEXT", "status TEXT", "session_id TEXT", "result TEXT",
            "error TEXT", "decision_note TEXT", "created_at INTEGER", "updated_at INTEGER", "feature_seq INTEGER",
            "reason TEXT", "note TEXT", "branch TEXT", "model TEXT", "usage TEXT", "quality TEXT",
        ],
        ["features"] =
        [
            "project_id TEXT", "seq INTEGER", "kind TEXT", "title TEXT", "summary TEXT", "ref_seq INTEGER",
            "created_at INTEGER", "dropped_at INTEGER",
        ],
        ["goals"] = ["id TEXT", "title TEXT", "horizon TEXT", "created_at INTEGER", "archived_at INTEGER"],
        ["events"] = ["job_id TEXT", "seq INTEGER", "ts INTEGER", "agent TEXT", "type TEXT", "text TEXT"],
    };

    internal static IEnumerable<string> ColumnsFor(string table, int version) =>
        table == "projects" && version == 6
            ? RequiredColumns[table].Append("source_idea_id TEXT")
            : RequiredColumns[table];

    public BackupResult Backup(string sourceDbPath, string destinationPath)
    {
        var result = Copy(sourceDbPath, destinationPath, restore: false);
        return new(result.Status, result.Version, result.Counts) { Failure = result.Failure };
    }

    public RestoreResult Restore(string backupPath, string targetDbPath)
    {
        var result = Copy(backupPath, targetDbPath, restore: true);
        return new(result.Status, result.Version, result.Counts) { Failure = result.Failure };
    }

    private CopyResult Copy(string inputPath, string outputPath, bool restore)
    {
        var stage = FailureStage.PathValidation;
        try
        {
            var source = FullPath(inputPath);
            var destination = FullPath(outputPath);
            if (string.Equals(source, destination, PathComparison))
            {
                return new(BackupStatus.SameFile);
            }

            if (!SafeEntryExists(source))
            {
                return new(BackupStatus.SourceMissing);
            }
            var sourceIdentity = FileIdentity.AtPath(source);
            CheckSourceSidecars(source);

            if (DestinationOccupied(destination))
            {
                return new(BackupStatus.DestinationExists);
            }

            stage = FailureStage.SourceInspection;
            using var input = Open(source, SqliteOpenMode.ReadOnly);
            using var snapshot = input.BeginTransaction(deferred: true);
            if (Inspect(input, snapshot, stage) is { } sourceFailure)
            {
                return sourceFailure;
            }
            stage = FailureStage.SnapshotCopy;
            using var output = new TemporaryFile(destination);
            using (var candidate = Open(output.Path, SqliteOpenMode.ReadWrite))
            {
                input.BackupDatabase(candidate);
            }
            // SQLite kopyası WAL kipini de taşıyabilir. Salt okunur doğrulamadan önce ana dosyayı tek başına açılır kıl.
            stage = FailureStage.Checkpoint;
            using (var candidate = Open(output.Path, SqliteOpenMode.ReadWrite))
            using (var journal = candidate.CreateCommand())
            {
                journal.CommandText = "PRAGMA journal_mode = DELETE";
                if (!Equals(journal.ExecuteScalar(), "delete"))
                {
                    return new(BackupStatus.CheckpointFailed);
                }
            }
            stage = FailureStage.SnapshotCopy;
            CheckSourceSidecars(source);
            if (!SafeEntryExists(source) || FileIdentity.AtPath(source) != sourceIdentity)
            {
                return new(BackupStatus.UnsafePath);
            }
            snapshot.Rollback();
            input.Close();

            stage = FailureStage.CopyInspection;
            CopyResult inspection;
            using (var candidate = Open(output.Path, SqliteOpenMode.ReadOnly))
            {
                inspection = InspectCopy(candidate, stage);
                if (inspection.Status != BackupStatus.Success)
                {
                    return inspection;
                }

                if (!restore)
                {
                    // Depo v5'i yükseltebilir. Bu deneme yayımlanacak dosyadan ayrıdır.
                    stage = FailureStage.MigrationProbeCopy;
                    using var probe = new TemporaryFile(destination);
                    using (var testCopy = Open(probe.Path, SqliteOpenMode.ReadWrite))
                    {
                        candidate.BackupDatabase(testCopy);
                    }
                    if (!OpenStoreAndCheckpoint(probe.Path, null, ref stage))
                    {
                        return new(BackupStatus.CheckpointFailed);
                    }
                    probe.VerifyStandalone();
                }
            }

            if (restore)
            {
                if (!OpenStoreAndCheckpoint(output.Path, beforeCheckpoint, ref stage))
                {
                    return new(BackupStatus.CheckpointFailed);
                }
                output.VerifyStandalone();
                stage = FailureStage.MigratedInspection;
                using var migrated = Open(output.Path, SqliteOpenMode.ReadOnly);
                inspection = InspectCopy(migrated, stage);
                if (inspection.Status != BackupStatus.Success)
                {
                    return inspection;
                }
                if (inspection.Version != 6)
                {
                    return new(BackupStatus.NotBridgeDatabase);
                }
            }

            stage = FailureStage.Publication;
            if (DestinationOccupied(destination))
            {
                return new(BackupStatus.DestinationExists);
            }

            beforePublish?.Invoke();
            output.VerifyStandalone();
            if (SafeEntryExists(destination))
            {
                return new(BackupStatus.DestinationExists);
            }
            var publishedStamp = output.Stamp;
            try
            {
                if (!Publish(output.Path, destination))
                {
                    return new(BackupStatus.DestinationExists);
                }
            }
            catch (IOException)
            {
                if (DestinationOccupied(destination))
                {
                    return new(BackupStatus.DestinationExists);
                }
                throw;
            }

            var accepted = false;
            try
            {
                afterPublish?.Invoke();
                var sidecars = SidecarsExist(destination);
                accepted = !sidecars && output.Owns(destination) && output.Stamp == publishedStamp;
                return accepted ? inspection : new(BackupStatus.UnsafePath);
            }
            finally
            {
                if (!accepted)
                {
                    output.DeleteIfOwned(destination, publishedStamp);
                }
            }
        }
        catch (UnsafePathException)
        {
            return new(BackupStatus.UnsafePath);
        }
        catch (Exception ex) when (ex is InvalidOperationException or IOException or UnauthorizedAccessException or ArgumentException
            or NotSupportedException or SqliteException or EntryPointNotFoundException or DllNotFoundException)
        {
            var status = ex is InvalidOperationException or SqliteException { SqliteErrorCode: 1 or 11 or 26 }
                ? BackupStatus.IntegrityFailed
                : BackupStatus.IoFailed;
            var reason = ex switch
            {
                SqliteException { SqliteErrorCode: 11 or 26 } => FailureReason.SqliteDatabaseError,
                _ when stage == FailureStage.Migration => FailureReason.MigrationFailed,
                SqliteException => FailureReason.SqliteError,
                InvalidOperationException => FailureReason.InvalidOperation,
                _ => FailureReason.IoError,
            };
            return new(status) { Failure = $"{reason} {stage} {Describe(ex)}" };
        }
    }

    // Teşhis için tür ve HResult yeter. İleti yol taşıyabildiği için alınmaz.
    internal static string Describe(Exception ex) => ex is SqliteException sqlite
        ? $"{ex.GetType().Name} 0x{ex.HResult:X8} sqlite={sqlite.SqliteExtendedErrorCode}"
        : $"{ex.GetType().Name} 0x{ex.HResult:X8}";

    private static bool OpenStoreAndCheckpoint(string path, Func<string, IDisposable>? beforeCheckpoint, ref FailureStage stage)
    {
        // Bu açık bağlantı WAL'ın son bağlantı kapanırken örtük olarak işlenmesini önler.
        stage = FailureStage.Checkpoint;
        using var checkpoint = Open(path, SqliteOpenMode.ReadWrite);
        using var command = checkpoint.CreateCommand();
        command.CommandText = "PRAGMA journal_mode = WAL";
        if (!Equals(command.ExecuteScalar(), "wal"))
        {
            return false;
        }
        command.CommandText = "PRAGMA user_version";
        _ = command.ExecuteScalar();

        // SqliteJobStore'un bağlantı dizesiyle yalnız bu rasgele geçici yolun havuzunu kapat.
        using var pool = new SqliteConnection(new SqliteConnectionStringBuilder
        {
            DataSource = path,
            ForeignKeys = true,
            DefaultTimeout = 30,
        }.ToString());
        try
        {
            stage = FailureStage.Migration;
            new SqliteJobStore(path, new SystemClock()).Initialize();
            stage = FailureStage.Checkpoint;
        }
        finally
        {
            SqliteConnection.ClearPool(pool);
        }

        using (beforeCheckpoint?.Invoke(path))
        {
            // TRUNCATE bekleyen okuyucu varsa beklemeden sonucu döndürsün.
            command.CommandText = "PRAGMA busy_timeout = 0";
            command.ExecuteNonQuery();
            command.CommandText = "PRAGMA wal_checkpoint(TRUNCATE)";
            using var status = command.ExecuteReader();
            if (!status.Read() || status.GetInt32(0) != 0 || status.GetInt32(1) != 0 || status.GetInt32(2) != 0)
            {
                return false;
            }
        }

        // Yayımlanan dosya WAL/SHM/-journal olmadan salt okunur açılabilsin.
        command.CommandText = "PRAGMA journal_mode = DELETE";
        return Equals(command.ExecuteScalar(), "delete");
    }

    private static bool Publish(string source, string destination)
    {
        if (OperatingSystem.IsLinux())
        {
            // File.Move(overwrite: false) Unix'te varlık denetiminden sonra rename kullanabilir.
            const int currentDirectory = -100;
            const uint noReplace = 1;
            if (RenameAt2(currentDirectory, source, currentDirectory, destination, noReplace) == 0)
            {
                return true;
            }
            if (Marshal.GetLastPInvokeError() == 17) // EEXIST
            {
                return false;
            }
            throw new IOException();
        }

        File.Move(source, destination, overwrite: false);
        return true;
    }

    private static SqliteConnection Open(string path, SqliteOpenMode mode)
    {
        var connection = new SqliteConnection(new SqliteConnectionStringBuilder
        {
            DataSource = path,
            Mode = mode,
            Pooling = false,
        }.ToString());
        try
        {
            connection.Open();
            return connection;
        }
        catch
        {
            connection.Dispose();
            throw;
        }
    }

    private static CopyResult InspectCopy(SqliteConnection connection, FailureStage stage)
    {
        if (Inspect(connection, null, stage) is { } failure)
        {
            return failure;
        }
        using var command = connection.CreateCommand();
        command.CommandText = "PRAGMA user_version";
        var version = Convert.ToInt32(command.ExecuteScalar());
        var counts = new Dictionary<string, long>();
        foreach (var table in RequiredColumns.Keys)
        {
            command.CommandText = $"SELECT count(*) FROM main.{table}";
            counts[table] = Convert.ToInt64(command.ExecuteScalar());
        }
        return new(BackupStatus.Success, version, counts);
    }

    private static CopyResult? Inspect(SqliteConnection connection, SqliteTransaction? transaction, FailureStage stage)
    {
        using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = "PRAGMA integrity_check";
        using (var integrity = command.ExecuteReader())
        {
            if (!integrity.Read() || integrity.GetString(0) != "ok" || integrity.Read())
            {
                return new(BackupStatus.IntegrityFailed) { Failure = $"{FailureReason.IntegrityCheckRejected} {stage}" };
            }
        }
        command.CommandText = "PRAGMA foreign_key_check";
        using (var foreignKeys = command.ExecuteReader())
        {
            if (foreignKeys.Read())
            {
                return new(BackupStatus.IntegrityFailed) { Failure = $"{FailureReason.ForeignKeyCheckRejected} {stage}" };
            }
        }

        command.CommandText = "PRAGMA user_version";
        var version = Convert.ToInt32(command.ExecuteScalar());
        if (version > 6)
        {
            return new(BackupStatus.NewerSchema);
        }
        if (version == 0)
        {
            command.CommandText = "SELECT count(*) FROM main.sqlite_schema WHERE type = 'table' AND name IN ('jobs', 'events')";
            return new(Equals(command.ExecuteScalar(), 2L) ? BackupStatus.UnsupportedSchema : BackupStatus.NotBridgeDatabase);
        }
        if (version is >= 1 and <= 4)
        {
            return new(BackupStatus.UnsupportedSchema);
        }
        if (version is not (5 or 6))
        {
            return new(BackupStatus.NotBridgeDatabase);
        }

        return HasBridgeStructure(command, version) ? null : new(BackupStatus.NotBridgeDatabase);
    }

    private static bool HasBridgeStructure(SqliteCommand command, int version)
    {
        foreach (var table in RequiredColumns.Keys)
        {
            command.CommandText = $"SELECT count(*) FROM pragma_table_list WHERE schema = 'main' AND type = 'table' AND name = '{table}'";
            if (!Equals(command.ExecuteScalar(), 1L))
            {
                return false;
            }
            command.CommandText = $"SELECT name, type FROM pragma_table_xinfo('{table}', 'main') WHERE hidden = 0";
            using var columns = command.ExecuteReader();
            var actual = new HashSet<string>(StringComparer.Ordinal);
            while (columns.Read())
            {
                actual.Add($"{columns.GetString(0)} {columns.GetString(1).ToUpperInvariant()}");
            }
            if (!actual.IsSupersetOf(ColumnsFor(table, version)))
            {
                return false;
            }
        }

        // İsim tek başına yeterli değil. İki desteklenen şema aynı koşulsuz ABORT tanımını taşır.
        foreach (var action in new[] { "update", "delete" })
        {
            command.CommandText = $"SELECT sql FROM main.sqlite_schema WHERE type = 'trigger' AND tbl_name = 'events' AND name = 'events_no_{action}'";
            var expected = $"CREATE TRIGGER events_no_{action} BEFORE {action} ON events BEGIN SELECT RAISE(ABORT, 'events are append-only'); END";
            if (command.ExecuteScalar() is not string sql
                || !string.Equals(string.Join(' ', sql.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries)),
                    expected, StringComparison.OrdinalIgnoreCase))
            {
                return false;
            }
        }
        return true;
    }

    private static StringComparison PathComparison =>
        OperatingSystem.IsWindows() ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal;

    private static string FullPath(string path)
    {
        if (!OperatingSystem.IsWindows())
        {
            return Path.GetFullPath(path);
        }

        path = path.Replace(Path.AltDirectorySeparatorChar, Path.DirectorySeparatorChar);
        if (path.StartsWith(@"\\?\", StringComparison.Ordinal) || path.StartsWith(@"\\.\", StringComparison.Ordinal))
        {
            throw new UnsafePathException();
        }

        // Windows'ta son nokta/boşluk, ADS ve aygıt adları başka bir dosyayı gösterebilir.
        var parts = path[(Path.GetPathRoot(path)?.Length ?? 0)..].Split(Path.DirectorySeparatorChar);
        foreach (var part in parts)
        {
            if (part is "." or "..")
            {
                continue;
            }
            var stem = part.Split('.')[0].TrimEnd(' ').ToUpperInvariant();
            if (part.EndsWith('.') || part.EndsWith(' ') || part.Contains(':')
                || stem is "CON" or "PRN" or "AUX" or "NUL" or "CONIN$" or "CONOUT$"
                || (stem.Length == 4 && (stem.StartsWith("COM", StringComparison.Ordinal) || stem.StartsWith("LPT", StringComparison.Ordinal))
                    && "0123456789¹²³".Contains(stem[3])))
            {
                throw new UnsafePathException();
            }
        }
        return Path.GetFullPath(path);
    }

    private static bool SafeEntryExists(string path)
    {
        var parent = Path.GetDirectoryName(path);
        if (parent is not null && !SafeEntryExists(parent))
        {
            return false;
        }

        FileAttributes attributes;
        try
        {
            attributes = File.GetAttributes(path);
        }
        catch (Exception ex) when (ex is FileNotFoundException or DirectoryNotFoundException)
        {
            return false;
        }

        if ((attributes & FileAttributes.ReparsePoint) != 0)
        {
            throw new UnsafePathException();
        }
        if (OperatingSystem.IsWindows() && parent is not null)
        {
            // 8.3 dosya/klasör adlarını da reddet. Büyük/küçük harf farkı Windows'ta geçerli.
            var longPath = new StringBuilder(path.Length + 1);
            var length = GetLongPathName(path, longPath, (uint)longPath.Capacity);
            if (length == 0 || length >= longPath.Capacity || !string.Equals(path, longPath.ToString(), PathComparison))
            {
                throw new UnsafePathException();
            }
        }
        return true;
    }

    private static bool DestinationOccupied(string path)
    {
        var main = SafeEntryExists(path);
        return SidecarsExist(path) || main;
    }

    // Sıcak bir -journal, SQLite'ın ilk açılışında yeni dosyaya eski sayfaları geri yazar.
    // Bu yüzden -wal ve -shm ile aynı kurala bağlıdır. Her biri denetlenir; reparse noktası kısa devre ile atlanmaz.
    private static bool SidecarsExist(string path)
    {
        var wal = SafeEntryExists(path + "-wal");
        var shm = SafeEntryExists(path + "-shm");
        return SafeEntryExists(path + "-journal") || wal || shm;
    }

    private static void CheckSourceSidecars(string path)
    {
        foreach (var suffix in new[] { "-wal", "-shm", "-journal" })
        {
            var sidecar = path + suffix;
            if (SafeEntryExists(sidecar))
            {
                _ = FileIdentity.AtPath(sidecar);
            }
        }
    }

    private enum FailureReason
    {
        IntegrityCheckRejected,
        ForeignKeyCheckRejected,
        SqliteDatabaseError,
        MigrationFailed,
        SqliteError,
        InvalidOperation,
        IoError,
    }

    private enum FailureStage
    {
        PathValidation,
        SourceInspection,
        SnapshotCopy,
        CopyInspection,
        MigrationProbeCopy,
        Migration,
        Checkpoint,
        MigratedInspection,
        Publication,
    }

    private sealed record CopyResult(BackupStatus Status, int? Version, IReadOnlyDictionary<string, long> Counts)
    {
        public string? Failure { get; init; }

        public CopyResult(BackupStatus status) : this(status, null, new Dictionary<string, long>())
        {
        }
    }

    private sealed class UnsafePathException : IOException;

    private sealed class TemporaryFile : IDisposable
    {
        private readonly SafeFileHandle _handle;
        private readonly FileIdentity _identity;

        public TemporaryFile(string destination)
        {
            Path = destination + ".tmp-" + Guid.NewGuid().ToString("N");
            const FileShare share = FileShare.ReadWrite | FileShare.Delete;
            using var created = File.OpenHandle(Path, FileMode.CreateNew, FileAccess.ReadWrite, share);
            _identity = FileIdentity.FromHandle(created);

            // Açık tanıtıcı kimliğin yeniden kullanılmasını önler. Windows'ta yalnız okumayı
            // paylaşan bir yazanın dosyayı açabilmesi için elde kalan tanıtıcı salt okunur olmalı.
            SafeFileHandle? reader = null;
            try
            {
                reader = File.OpenHandle(Path, FileMode.Open, FileAccess.Read, share);
                if (FileIdentity.FromHandle(reader) != _identity)
                {
                    throw new UnsafePathException();
                }
                _handle = reader;
            }
            catch
            {
                reader?.Dispose();
                DeleteIfOwned(Path);
                throw;
            }
        }

        public string Path { get; }

        public (long Length, DateTime LastWriteTime) Stamp =>
            (RandomAccess.GetLength(_handle), File.GetLastWriteTimeUtc(_handle));

        public bool Owns(string path) => SafeEntryExists(path) && FileIdentity.AtPath(path) == _identity;

        public void VerifyStandalone()
        {
            if (!Owns(Path) || SidecarsExist(Path))
            {
                throw new UnsafePathException();
            }
        }

        public void DeleteIfOwned(string path, (long Length, DateTime LastWriteTime)? publishedStamp = null)
        {
            try
            {
                if (Owns(path) && (publishedStamp is null || Stamp == publishedStamp))
                {
                    File.Delete(path);
                }
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                // Belirsiz sahiplikte veya yol değiştiğinde dosyayı olduğu yerde bırak.
            }
        }

        public void Dispose()
        {
            DeleteIfOwned(Path);
            _handle.Dispose();
        }
    }

    private readonly record struct FileIdentity(ulong Volume, ulong Number)
    {
        public static FileIdentity AtPath(string path)
        {
            if (OperatingSystem.IsLinux())
            {
                // AT_FDCWD, AT_SYMLINK_NOFOLLOW. Aygıt/FIFO gibi dosyaları açmadan reddet.
                return LinuxIdentity(-100, path, 0x100);
            }

            using var handle = File.OpenHandle(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
            return FromHandle(handle);
        }

        public static FileIdentity FromHandle(SafeFileHandle handle)
        {
            if (OperatingSystem.IsLinux())
            {
                // AT_EMPTY_PATH ile açık dosyanın kimliği.
                return LinuxIdentity(handle.DangerousGetHandle().ToInt32(), "", 0x1000);
            }
            if (OperatingSystem.IsWindows() && GetFileInformationByHandle(handle, out var file)
                && file.LinkCount == 1 && file.Number != 0
                && (file.Attributes & (FileAttributes.Directory | FileAttributes.ReparsePoint | FileAttributes.Device)) == 0)
            {
                return new(file.Volume, file.Number);
            }
            throw new UnsafePathException();
        }

        private static FileIdentity LinuxIdentity(int descriptor, string path, int flags)
        {
            const uint fields = 0x105; // STATX_TYPE | STATX_NLINK | STATX_INO
            if (Statx(descriptor, path, flags, fields, out var file) != 0
                || (file.Mask & fields) != fields || (file.Mode & 0xF000) != 0x8000 || file.LinkCount != 1)
            {
                throw new UnsafePathException();
            }
            return new(((ulong)file.DeviceMajor << 32) | file.DeviceMinor, file.Inode);
        }
    }

    [StructLayout(LayoutKind.Explicit, Size = 256)]
    private struct LinuxStatx
    {
        [FieldOffset(0)] public uint Mask;
        [FieldOffset(16)] public uint LinkCount;
        [FieldOffset(28)] public ushort Mode;
        [FieldOffset(32)] public ulong Inode;
        [FieldOffset(136)] public uint DeviceMajor;
        [FieldOffset(140)] public uint DeviceMinor;
    }

    [StructLayout(LayoutKind.Explicit, Size = 52)]
    private struct WindowsFileInformation
    {
        [FieldOffset(0)] public FileAttributes Attributes;
        [FieldOffset(28)] public uint Volume;
        [FieldOffset(40)] public uint LinkCount;
        [FieldOffset(44)] private uint _numberHigh;
        [FieldOffset(48)] private uint _numberLow;

        public readonly ulong Number => ((ulong)_numberHigh << 32) | _numberLow;
    }

    [DllImport("libc", EntryPoint = "statx")]
    private static extern int Statx(int descriptor, [MarshalAs(UnmanagedType.LPUTF8Str)] string path, int flags,
        uint mask, out LinuxStatx file);

    [DllImport("libc", EntryPoint = "renameat2", SetLastError = true)]
    private static extern int RenameAt2(int oldDirectory, [MarshalAs(UnmanagedType.LPUTF8Str)] string oldPath,
        int newDirectory, [MarshalAs(UnmanagedType.LPUTF8Str)] string newPath, uint flags);

    [DllImport("kernel32.dll", ExactSpelling = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetFileInformationByHandle(SafeFileHandle handle, out WindowsFileInformation file);

    [DllImport("kernel32.dll", EntryPoint = "GetLongPathNameW", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern uint GetLongPathName(string shortPath, StringBuilder longPath, uint length);
}
