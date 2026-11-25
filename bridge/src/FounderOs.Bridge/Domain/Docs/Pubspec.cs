using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

public static partial class Pubspec
{
    [GeneratedRegex(@"^  ([A-Za-z0-9_]+)\s*:")]
    private static partial Regex PackageRegex();

    /// <summary>
    /// Üst düzey <c>dependencies:</c> ve <c>dev_dependencies:</c> altındaki tam iki boşluk girintili anahtarlar.
    /// Yorum ve boş satır atlanır; daha derin girintiler (<c>sdk: flutter</c>) paket sayılmaz.
    /// </summary>
    public static IReadOnlySet<string> Packages(string yaml)
    {
        var packages = new HashSet<string>(StringComparer.Ordinal);
        var inDeps = false;
        foreach (var line in Markdown.Lines(yaml))
        {
            if (line.Trim().Length == 0 || line.TrimStart().StartsWith('#'))
            {
                continue;
            }
            if (!char.IsWhiteSpace(line[0]))
            {
                var key = line.Split('#')[0].TrimEnd();
                inDeps = key is "dependencies:" or "dev_dependencies:";
                continue;
            }
            if (inDeps)
            {
                var match = PackageRegex().Match(line);
                if (match.Success)
                {
                    packages.Add(match.Groups[1].Value);
                }
            }
        }
        return packages;
    }
}
