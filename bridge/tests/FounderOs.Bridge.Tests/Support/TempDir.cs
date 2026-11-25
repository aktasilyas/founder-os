namespace FounderOs.Bridge.Tests.Support;

/// <summary>`%TEMP%\founder-os-bridge-tests\` altında geçici klasör. Git nesne dosyaları salt okunur olabilir; silmeden önce öznitelikler temizlenir.</summary>
public sealed class TempDir : IDisposable
{
    public string Path { get; }

    public TempDir(string prefix = "git")
    {
        Path = System.IO.Path.Combine(System.IO.Path.GetTempPath(), "founder-os-bridge-tests", prefix + "-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(Path);
    }

    public string Combine(params string[] parts) => System.IO.Path.Combine([Path, .. parts]);

    public void Dispose() => ForceDelete(Path);

    public static void ForceDelete(string dir)
    {
        if (!Directory.Exists(dir))
        {
            return;
        }
        try
        {
            foreach (var file in Directory.EnumerateFiles(dir, "*", SearchOption.AllDirectories))
            {
                File.SetAttributes(file, FileAttributes.Normal);
            }
            Directory.Delete(dir, recursive: true);
        }
        catch (IOException)
        {
        }
        catch (UnauthorizedAccessException)
        {
        }
    }
}
