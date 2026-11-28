using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

public sealed record PlanDocument(string Architecture, string Roadmap, IReadOnlyList<(string Title, string Summary)> Items);

public static partial class PlanDocuments
{
    public const int MaxItems = 12;
    private const int MaxTitle = 60;
    private const string RoadmapHeading = "# Yol haritası";
    private const string ArchitectureHeading = "# Mimari";

    [GeneratedRegex(@"^\s*\d+[.)]\s+(.+?):\s+(.+)$")]
    private static partial Regex ItemRegex();

    /// <summary>
    /// Metin kod çiti dışındaki tek, tam <c># Yol haritası</c> satırından bölünür (mimari, yol haritası). Mimari belge, bu satırdan
    /// önceki çit dışı ilk <c># Mimari</c> satırından başlar (öncesindeki giriş metni atılır); böyle satır yoksa bölme noktasından
    /// önceki bütün metindir. Maddeler <c>## Özellikler</c> altındaki numaralı satırlardır. Kapanmamış çit ya da birden çok bölme
    /// noktası hatadır. Başarısızsa Error dolu ve Türkçe.
    /// </summary>
    public static (PlanDocument? Document, string? Error) Parse(string text)
    {
        var lines = Markdown.Lines(text).ToList();
        var (inside, unclosed) = Markdown.Fences(lines);
        if (unclosed)
        {
            return (null, "Mimar çıktısında kapanmamış kod çiti var.");
        }

        var splits = Enumerable.Range(0, lines.Count).Where(i => !inside[i] && lines[i].TrimEnd() == RoadmapHeading).ToList();
        if (splits.Count == 0)
        {
            return (null, "Mimar çıktısında `# Yol haritası` başlığı yok.");
        }
        if (splits.Count > 1)
        {
            return (null, "Mimar çıktısında birden çok `# Yol haritası` başlığı var.");
        }
        var split = splits[0];

        var start = Enumerable.Range(0, split).FirstOrDefault(i => !inside[i] && lines[i].TrimEnd() == ArchitectureHeading, 0);
        var architecture = string.Join("\n", lines.Skip(start).Take(split - start)).Trim();
        var roadmap = string.Join("\n", lines.Skip(split)).Trim();

        var items = new List<(string Title, string Summary)>();
        foreach (var line in Markdown.Section(roadmap, "Özellikler"))
        {
            var match = ItemRegex().Match(line);
            if (!match.Success)
            {
                continue;
            }
            var title = match.Groups[1].Value.Trim();
            if (title.Length > MaxTitle)
            {
                title = title[..MaxTitle].TrimEnd();
            }
            items.Add((title, match.Groups[2].Value.Trim()));
        }

        if (items.Count == 0)
        {
            return (null, "Yol haritasında özellik bulunamadı.");
        }
        if (items.Count > MaxItems)
        {
            return (null, "Yol haritasında en çok 12 özellik olabilir.");
        }
        return (new PlanDocument(architecture, roadmap, items), null);
    }
}
