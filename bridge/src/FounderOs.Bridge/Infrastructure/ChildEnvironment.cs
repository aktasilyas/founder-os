using System.Collections;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Alt süreçlere (claude, git, flutter, dart ...) geçen ortamın tek kaynağı: izin listesi. Listede olmayan hiçbir değişken
/// (köprü belirteci, API anahtarları, barındırıcı oturum değişkenleri) çocuğa geçmez; önek ya da joker yoktur.
/// </summary>
public static class ChildEnvironment
{
    public static readonly IReadOnlyList<string> Allowed =
    [
        "SystemRoot", "SystemDrive", "windir", "ComSpec", "PATHEXT", "PATH", "TEMP", "TMP",
        "USERPROFILE", "HOMEDRIVE", "HOMEPATH", "HOME", "USERNAME", "USERDOMAIN", "APPDATA", "LOCALAPPDATA",
        "ProgramData", "ProgramFiles", "ProgramFiles(x86)", "ProgramW6432",
        "CommonProgramFiles", "CommonProgramFiles(x86)", "CommonProgramW6432",
        "PROCESSOR_ARCHITECTURE", "NUMBER_OF_PROCESSORS", "OS", "LANG",
        "JAVA_HOME", "ANDROID_HOME", "ANDROID_SDK_ROOT", "FLUTTER_ROOT", "PUB_CACHE", "PUB_HOSTED_URL",
        "FLUTTER_STORAGE_BASE_URL", "GRADLE_USER_HOME", "DOTNET_ROOT", "NUGET_PACKAGES", "CHROME_EXECUTABLE",
    ];

    /// <summary>Çağıranın `extra` ile açıkça verebileceği adlar (yalnız git istemcisi için).</summary>
    public static readonly IReadOnlyList<string> ExtraAllowed =
    [
        "GIT_TERMINAL_PROMPT", "GIT_EDITOR", "GIT_SEQUENCE_EDITOR", "GIT_PAGER", "GIT_ASKPASS", "GCM_INTERACTIVE",
        "GIT_CONFIG_GLOBAL", "GIT_CONFIG_NOSYSTEM", "HOME",
    ];

    private static readonly HashSet<string> AllowedSet = new(Allowed, StringComparer.OrdinalIgnoreCase);
    private static readonly HashSet<string> ExtraSet = new(ExtraAllowed, StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// `target` boşaltılır; `parent`'tan yalnız <see cref="Allowed"/> adları (harf duyarsız) kopyalanır; `extra` en son yazılır.
    /// `extra`'daki her ad <see cref="ExtraAllowed"/> içinde olmalıdır (harf duyarsız); değilse <see cref="ArgumentException"/>.
    /// </summary>
    public static void Apply(IDictionary<string, string?> target, IReadOnlyDictionary<string, string?> parent,
        IReadOnlyDictionary<string, string>? extra = null)
    {
        if (extra is not null)
        {
            foreach (var name in extra.Keys.Where(k => !ExtraSet.Contains(k)))
            {
                throw new ArgumentException($"Ortam değişkeni izinli değil: {name}", nameof(extra));
            }
        }
        target.Clear();
        foreach (var (key, value) in parent)
        {
            if (AllowedSet.Contains(key))
            {
                target[key] = value;
            }
        }
        if (extra is not null)
        {
            foreach (var (key, value) in extra)
            {
                target[key] = value;
            }
        }
    }

    /// <summary>Sürecin o anki ortamı.</summary>
    public static IReadOnlyDictionary<string, string?> Current()
    {
        var result = new Dictionary<string, string?>(StringComparer.OrdinalIgnoreCase);
        foreach (DictionaryEntry entry in Environment.GetEnvironmentVariables())
        {
            result[(string)entry.Key] = (string?)entry.Value;
        }
        return result;
    }
}
