using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

public sealed record PlanDocument(string Architecture, string Roadmap, IReadOnlyList<(string Title, string Summary)> Items);

public static partial class PlanDocuments
{
    public const int MaxItems = 12;
    private const int MaxTitle = 60;
    private const string RoadmapHeading = "# Yol haritası";

    [GeneratedRegex(@"^\s*\d+[.)]\s+(.+?):\s+(.+)$")]
    private static partial Regex ItemRegex();

    /// <summary>
    /// Metin tam <c># Yol haritası</c> satırından bölünür (mimari, yol haritası). Maddeler <c>## Özellikler</c> altındaki numaralı satırlardır.
    /// Başarısızsa Error dolu ve Türkçe.
    /// </summary>
    public static (PlanDocument? Document, string? Error) Parse(string text)
    {
        var lines = Markdown.Lines(text).ToList();
        var split = lines.FindIndex(l => l.TrimEnd() == RoadmapHeading);
        if (split < 0)
        {
            return (null, "Mimar çıktısında `# Yol haritası` başlığı yok.");
        }

        var architecture = string.Join("\n", lines.Take(split)).Trim();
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
