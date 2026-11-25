using FounderOs.Bridge.Infrastructure;
using Microsoft.Data.Sqlite;

namespace FounderOs.Bridge.Tests.Support;

public sealed class TempDb : IDisposable
{
    public string Path { get; } = System.IO.Path.Combine(
        System.IO.Path.GetTempPath(), "founder-os-bridge-tests", Guid.NewGuid().ToString("N") + ".db");

    public FixedClock Clock { get; } = FixedClock.Default();

    public SqliteJobStore CreateStore()
    {
        var store = new SqliteJobStore(Path, Clock);
        store.Initialize();
        return store;
    }

    /// <summary>Test çıktısındaki Fixtures klasöründen bir veritabanını bu geçici yola kopyalar; asıl dosya açılmaz.</summary>
    public void CopyFixture(string name)
    {
        Directory.CreateDirectory(System.IO.Path.GetDirectoryName(Path)!);
        File.Copy(System.IO.Path.Combine(AppContext.BaseDirectory, "Fixtures", name), Path, overwrite: true);
    }

    /// <summary>Depodan bağımsız, havuzsuz ham bağlantı.</summary>
    public SqliteConnection OpenRaw()
    {
        var conn = new SqliteConnection($"Data Source={Path};Pooling=False");
        conn.Open();
        return conn;
    }

    public void Dispose()
    {
        SqliteConnection.ClearAllPools();
        foreach (var file in new[] { Path, Path + "-wal", Path + "-shm" })
        {
            try
            {
                File.Delete(file);
            }
            catch (IOException)
            {
            }
        }
    }
}
