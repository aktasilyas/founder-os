using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Mimarın görev tanımı iletisinden <c>gorev.md</c>'ye yazılacak belgeyi ayırır. Belge, kod çiti dışında, satır başında
/// <c>"# Görev: "</c> ve bir adla başlayan <b>tek</b> satırdan çıktının sonuna dek uzanır; öncesindeki giriş metni atılır.
/// Çit kuralı <see cref="Markdown.Fences"/> içindedir.
/// Sıfır ya da birden çok başlık, yalnız çit içindeki başlık, adı boş başlık, boş gövde ve metin biterken açık kalan çit
/// reddedilir (<c>null</c>): sınır belirsizse belge yoktur.
/// </summary>
public static class TaskDocument
{
    public const string Heading = "# Görev: ";

    public static string? Extract(string result)
    {
        // Baştaki boşluk ve BOM ne denetimi ne de gorev.md'yi bozar.
        var text = result.TrimStart().TrimStart('\uFEFF').TrimStart();
        var lines = new List<string>();
        var starts = new List<int>();
        var pos = 0;
        while (pos < text.Length)
        {
            var end = text.IndexOf('\n', pos);
            starts.Add(pos);
            lines.Add(text[pos..(end < 0 ? text.Length : end)].TrimEnd('\r'));
            pos = end < 0 ? text.Length : end + 1;
        }

        var (inside, unclosed) = Markdown.Fences(lines);
        if (unclosed)
        {
            return null;
        }

        int? heading = null;
        for (var i = 0; i < lines.Count; i++)
        {
            if (inside[i] || !IsHeading(lines[i]))
            {
                continue;
            }
            if (heading is not null)
            {
                return null;
            }
            heading = i;
        }
        if (heading is not { } at)
        {
            return null;
        }
        var bodyStart = at + 1 < starts.Count ? starts[at + 1] : text.Length;
        if (string.IsNullOrWhiteSpace(text[bodyStart..]))
        {
            return null;
        }
        return text[starts[at]..];
    }

    private static bool IsHeading(string line) =>
        line.StartsWith(Heading, StringComparison.Ordinal) && !string.IsNullOrWhiteSpace(line[Heading.Length..]);
}
