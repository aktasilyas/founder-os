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
