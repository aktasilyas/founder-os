namespace FounderOs.Bridge.Application;

/// <summary>Ortam değişkenlerinden (`Bridge__*`) okunan ayarlar.</summary>
public sealed class BridgeOptions
{
    public const string SectionName = "Bridge";
    public const int MinTokenLength = 32;

    /// <summary>Köprünün açılmak için istediği rol dosyaları.</summary>
    public static readonly IReadOnlyList<string> RoleFiles =
        ["degismez-kurallar.md", "arastirmaci.md", "sef.md", "gelistirici.md", "inceleyici.md"];

    private const string TemplateMarker = "AGENTS.md";

    public string Token { get; set; } = "";

    public string ProjectsRoot { get; set; } = "";

    public string DbPath { get; set; } = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "FounderOS", "bridge.db");

    public string ClaudePath { get; set; } = "claude";

    public string Urls { get; set; } = "http://127.0.0.1:5080";

    public string RolesDir { get; set; } = DefaultRolesDir();

    /// <summary>Yeni projelerin kopyalandığı şablon klasörü (repo içindeki `bridge/templates/proje`).</summary>
    public string TemplatesDir { get; set; } = DefaultTemplatesDir();

    public string TempDir { get; set; } = Path.Combine(Path.GetTempPath(), "founder-os-bridge");

    public TimeSpan RunTimeout { get; set; } = TimeSpan.FromMinutes(30);

    /// <summary>Boş liste: ayarlar geçerli. Aksi hâlde Türkçe nedenler.</summary>
    public IReadOnlyList<string> Validate()
    {
        var errors = new List<string>();
        if (string.IsNullOrWhiteSpace(Token) || Token.Length < MinTokenLength)
        {
            errors.Add($"Bridge__Token en az {MinTokenLength} karakter olmalı.");
        }
        if (string.IsNullOrWhiteSpace(ProjectsRoot))
        {
            errors.Add("Bridge__ProjectsRoot boş olamaz.");
        }
        var missingRoles = RoleFiles.Where(f => !File.Exists(Path.Combine(RolesDir, f))).ToList();
        if (missingRoles.Count > 0)
        {
            errors.Add($"Rol dosyası bulunamadı ({RolesDir}): {string.Join(", ", missingRoles)}");
        }
        if (!File.Exists(Path.Combine(TemplatesDir, TemplateMarker)))
        {
            errors.Add($"Proje şablonu bulunamadı: {TemplatesDir}");
        }
        return errors;
    }

    /// <summary>Çalıştırılan dosyadan yukarı doğru `roles/degismez-kurallar.md` taşıyan ilk klasör (repo içindeki `bridge/roles`).</summary>
    public static string DefaultRolesDir()
    {
        for (var dir = new DirectoryInfo(AppContext.BaseDirectory); dir is not null; dir = dir.Parent)
        {
            var candidate = Path.Combine(dir.FullName, "roles");
            if (File.Exists(Path.Combine(candidate, "degismez-kurallar.md")))
            {
                return candidate;
            }
        }
        return Path.Combine(AppContext.BaseDirectory, "roles");
    }

    /// <summary>Çalıştırılan dosyadan yukarı doğru `templates/proje/AGENTS.md` taşıyan ilk klasör (repo içindeki `bridge/templates/proje`).</summary>
    public static string DefaultTemplatesDir()
    {
        for (var dir = new DirectoryInfo(AppContext.BaseDirectory); dir is not null; dir = dir.Parent)
        {
            var candidate = Path.Combine(dir.FullName, "templates", "proje");
            if (File.Exists(Path.Combine(candidate, TemplateMarker)))
            {
                return candidate;
            }
        }
        return Path.Combine(AppContext.BaseDirectory, "templates", "proje");
    }
}
