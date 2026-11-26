namespace FounderOs.Bridge.Domain;

/// <summary>
/// Commit'e girmemesi gereken sır dosyalarının adları. Bir dosya adı süzgecidir: içerik taramaz ve aynı kullanıcıda çalışan
/// kötü niyetli koda karşı güvenlik sınırı değildir. Yerel exclude bloğunun sır satırları (<see cref="SecretPatterns"/>) ve
/// aşamalanan yol denetimi (<see cref="IsProtectedName"/>) aynı listeden üretilir.
/// </summary>
public static class ProtectedPaths
{
    public const string BlockBegin = "# founder-os:begin (köprü yönetir)";
    public const string BlockEnd = "# founder-os:end";

    private const string EnvName = ".env";
    private const string EnvPrefix = ".env.";
    private const string EnvExample = ".env.example";

    private static readonly string[] ExactNames = ["key.properties"];

    private static readonly string[] Extensions = [".jks", ".keystore", ".p12", ".pfx", ".pem", ".key", ".p8", ".mobileprovision"];

    /// <summary>Sır olmayan, yalnız gürültü olan yerel çıktılar (Flutter, Android, iOS).</summary>
    private static readonly string[] BuildNoise =
    [
        "**/android/local.properties",
        "**/android/.gradle/",
        "**/ios/Flutter/Generated.xcconfig",
        "**/ios/Flutter/flutter_export_environment.sh",
        "**/ephemeral/",
        ".flutter-plugins",
        ".flutter-plugins-dependencies",
    ];

    /// <summary>Exclude bloğunun sır satırları; <see cref="IsProtectedName"/> ile aynı kapsam.</summary>
    public static IReadOnlyList<string> SecretPatterns { get; } =
    [
        EnvName,
        EnvPrefix + "*",
        "!" + EnvExample,
        .. ExactNames.Select(n => "**/" + n),
        .. Extensions.Select(e => "**/*" + e),
    ];

    /// <summary>`.git/info/exclude` içindeki yönetilen bloğun satırları (işaret satırları hariç).</summary>
    public static IReadOnlyList<string> ExcludePatterns { get; } = [.. SecretPatterns, .. BuildNoise];

    /// <summary>Tek yol bileşeni; harf duyarsız.</summary>
    public static bool IsProtectedName(string name)
    {
        if (name.Equals(EnvName, StringComparison.OrdinalIgnoreCase))
        {
            return true;
        }
        if (name.StartsWith(EnvPrefix, StringComparison.OrdinalIgnoreCase))
        {
            return !name.Equals(EnvExample, StringComparison.OrdinalIgnoreCase);
        }
        return ExactNames.Any(n => name.Equals(n, StringComparison.OrdinalIgnoreCase))
            || Extensions.Any(e => name.EndsWith(e, StringComparison.OrdinalIgnoreCase));
    }

    /// <summary>`/` ayraçlı git yolunun herhangi bir bileşeni korumalıysa true.</summary>
    public static bool IsProtectedPath(string gitPath) => gitPath.Split('/').Any(IsProtectedName);
}

/// <summary>Aşamalanan değişiklikte korumalı bir yol var; commit atılmadı, index ve çalışma ağacı olduğu gibi bırakıldı.</summary>
public sealed class ProtectedPathStagedException(IReadOnlyList<string> paths, string? context = null)
    : Exception("Korumalı dosya commit'e giremez: " + string.Join(", ", paths) + (context is null ? "" : $" ({context})"))
{
    public IReadOnlyList<string> Paths { get; } = paths;
}
