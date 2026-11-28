using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Mimarın görev tanımı iletisinden <c>gorev.md</c>'ye yazılacak belgeyi ayırır. Belge, kod çiti dışında, satır başında
/// <c>"# Görev: "</c> ve bir adla başlayan <b>tek</b> satırdan çıktının sonuna dek uzanır; öncesindeki giriş metni atılır.
/// Çit kuralı <see cref="Markdown.Fences"/> içindedir.
/// Sıfır ya da birden çok başlık, yalnız çit içindeki başlık, adı boş başlık, boş gövde, metin biterken açık kalan çit ve
/// başlıktan sonra çit dışında dolu bir <c>## Kabul ölçütleri</c> bölümü olmayan belge reddedilir (<c>null</c>): sınır belirsizse belge yoktur.
/// </summary>
public static class TaskDocument
{
    public const string Heading = "# Görev: ";
    public const string AcceptanceHeading = "## Kabul ölçütleri";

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
        if (string.IsNullOrWhiteSpace(text[bodyStart..]) || !HasAcceptanceCriteria(lines, inside, at + 1))
        {
            return null;
        }
        return text[starts[at]..];
    }

    /// <summary>
    /// <paramref name="from"/> satırından sonra çit dışında tam <c>## Kabul ölçütleri</c> satırı ve altında, bir sonraki çit dışı
    /// <c>## </c> satırına ya da metnin sonuna dek en az bir boş olmayan satır.
    /// </summary>
    private static bool HasAcceptanceCriteria(List<string> lines, IReadOnlyList<bool> inside, int from)
    {
        var inSection = false;
        for (var i = from; i < lines.Count; i++)
        {
            var outside = !inside[i];
            if (outside && lines[i].TrimEnd() == AcceptanceHeading)
            {
                inSection = true;
                continue;
            }
            if (!inSection)
            {
                continue;
            }
            if (outside && lines[i].StartsWith("## ", StringComparison.Ordinal))
            {
                inSection = false;
                continue;
            }
            if (!string.IsNullOrWhiteSpace(lines[i]))
            {
                return true;
            }
        }
        return false;
    }

    private static bool IsHeading(string line) =>
        line.StartsWith(Heading, StringComparison.Ordinal) && !string.IsNullOrWhiteSpace(line[Heading.Length..]);
}
