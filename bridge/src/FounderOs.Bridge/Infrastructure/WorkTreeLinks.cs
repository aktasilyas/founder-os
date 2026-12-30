using System.Runtime.InteropServices;
using FounderOs.Bridge.Application;
using Microsoft.Win32.SafeHandles;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Git adımından önce proje klasöründe bağ arar (P0 B4, 1. dilim). Git'in dokunacağı her yol ve proje köküne kadar olan üst
/// klasörleri denetlenir: ayrıştırma noktası (dizin bağlantısı, sembolik bağ, ötekiler) ve Windows'ta bağ sayısı 1'den büyük
/// dosya rettir. Yukarıdan aşağı yürünür ve ilk bağda durulur: bağın içine girilmez, hedefi okunmaz. Proje kökünün üstüne
/// bakılmaz. Hiçbir şey silinmez ve değiştirilmez. Sınır: taramadan sonra kurulan bağ yakalanmaz.
/// </summary>
internal static class WorkTreeLinks
{
    public const int ListedPathLimit = 5;
    public const string UnreadableListMessage = "Git'in dosya listesi okunamadı; git işlemi yapılmadı.";

    private const string LinkKind = "dizin ya da sembolik bağ";
    private const string HardLinkKind = "sabit bağ";

    /// <summary>
    /// NUL ayrımlı yol listesi (`ls-files -z`, `ls-tree -z --name-only`). Sondaki `/` (iç içe depo) atılır. NUL ile bitmeyen
    /// çıktı, boş, `.` ya da `..` bileşeni ve UTF-8 olarak çözülememiş ad <see cref="GitException"/> atar (fail-closed).
    /// </summary>
    public static IReadOnlyList<string> ParsePaths(string output)
    {
        if (output.Length == 0)
        {
            return [];
        }
        if (!output.EndsWith('\0'))
        {
            throw new GitException(UnreadableListMessage);
        }
        var paths = output[..^1].Split('\0').Select(p => p.EndsWith('/') ? p[..^1] : p).ToList();
        return paths.All(IsReadable) ? paths : throw new GitException(UnreadableListMessage);
    }

    /// <summary>`.git` ve verilen yollarda bağ varsa ya da biri okunamıyorsa <see cref="GitException"/>; diskte olmayan yol ihlal değildir.</summary>
    public static void ThrowIfLinked(string root, IEnumerable<string> paths)
    {
        var seen = new Dictionary<string, bool>(StringComparer.Ordinal);
        var violations = new List<string>();
        foreach (var path in paths.Prepend(".git"))
        {
            for (var end = path.IndexOf('/'); ; end = path.IndexOf('/', end + 1))
            {
                var part = end < 0 ? path : path[..end];
                if (!seen.TryGetValue(part, out var descend))
                {
                    var (isFolder, kind) = Inspect(root, part);
                    if (kind is not null)
                    {
                        violations.Add($"{part} ({kind})");
                    }
                    seen[part] = descend = isFolder;
                }
                if (end < 0 || !descend)
                {
                    break;
                }
            }
        }
        if (violations.Count == 0)
        {
            return;
        }
        var rest = violations.Count - ListedPathLimit;
        throw new GitException("Proje klasöründe bağ bulundu; git işlemi yapılmadı: "
            + string.Join(", ", violations.Take(ListedPathLimit)) + (rest > 0 ? $" ve {rest} yol daha" : ""));
    }

    /// <summary>Windows'ta `\` git yolunda ayraç değil ad karakteridir; dosya sistemi onu ayraç okuyacağı için reddedilir.</summary>
    private static bool IsReadable(string path) =>
        !path.Contains('\uFFFD')
        && !(OperatingSystem.IsWindows() && path.Contains('\\'))
        && path.Split('/').All(part => part is not ("" or "." or ".."));

    /// <summary>Yolun gerçek bir klasör olup olmadığı (altına inilir) ve bağsa türü. "Yok" dışındaki her okuma hatası rettir.</summary>
    private static (bool IsFolder, string? Kind) Inspect(string root, string relative)
    {
        var full = Path.Combine(root, relative);
        try
        {
            var attributes = File.GetAttributes(full);
            if (attributes.HasFlag(FileAttributes.ReparsePoint))
            {
                return (false, LinkKind);
            }
            if (attributes.HasFlag(FileAttributes.Directory))
            {
                return (true, null);
            }
            return (false, OperatingSystem.IsWindows() && LinkCount(full) > 1 ? HardLinkKind : null);
        }
        catch (Exception ex) when (ex is FileNotFoundException or DirectoryNotFoundException)
        {
            return (false, null);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or ArgumentException or NotSupportedException)
        {
            throw new GitException($"Proje klasöründeki yol okunamadı; git işlemi yapılmadı: {relative}");
        }
    }

    private static uint LinkCount(string path)
    {
        using var handle = File.OpenHandle(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete);
        return GetFileInformationByHandle(handle, out var file) ? file.LinkCount : throw new IOException("Bağ sayısı okunamadı.");
    }

    /// <summary>`BY_HANDLE_FILE_INFORMATION`; yalnız bağ sayısı okunur.</summary>
    [StructLayout(LayoutKind.Explicit, Size = 52)]
    private struct WindowsFileInformation
    {
        [FieldOffset(40)] public uint LinkCount;
    }

    [DllImport("kernel32.dll", ExactSpelling = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetFileInformationByHandle(SafeFileHandle handle, out WindowsFileInformation file);
}
