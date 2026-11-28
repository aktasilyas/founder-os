namespace FounderOs.Bridge.Application;

/// <summary>
/// Mimarın görev tanımı iletisinden <c>gorev.md</c>'ye yazılacak belgeyi ayırır. Belge, kod çiti dışında, satır başında
/// <c>"# Görev: "</c> ve bir adla başlayan <b>tek</b> satırdan çıktının sonuna dek uzanır; öncesindeki giriş metni atılır.
/// Çit: satır başında (baştaki boşluklardan sonra) en az üç aynı karakter (<c>`</c> ya da <c>~</c>); karakteri ve uzunluğu saklanır.
/// Kapanış: aynı karakterden, açılıştan kısa olmayan bir dizi ve ardından yalnız boşluk; başka satır çit içeriğidir.
/// Sıfır ya da birden çok başlık, yalnız çit içindeki başlık, adı boş başlık, boş gövde ve metin biterken açık kalan çit
/// reddedilir (<c>null</c>): sınır belirsizse belge yoktur.
/// </summary>
public static class TaskDocument
{
    public const string Heading = "# Görev: ";
    private const int MinFence = 3;

    public static string? Extract(string result)
    {
        // Baştaki boşluk ve BOM ne denetimi ne de gorev.md'yi bozar.
        var text = result.TrimStart().TrimStart('\uFEFF').TrimStart();
        int? start = null;
        int? bodyStart = null;
        (char Mark, int Length)? fence = null;
        var pos = 0;
        while (pos < text.Length)
        {
            var end = text.IndexOf('\n', pos);
            var next = end < 0 ? text.Length : end + 1;
            var line = text[pos..(end < 0 ? text.Length : end)].TrimEnd('\r');
            if (fence is { } open)
            {
                if (Closes(line, open.Mark, open.Length))
                {
                    fence = null;
                }
            }
            else if (Opening(line) is { } opened)
            {
                fence = opened;
            }
            else if (IsHeading(line))
            {
                if (start is not null)
                {
                    return null;
                }
                start = pos;
                bodyStart = next;
            }
            pos = next;
        }
        if (fence is not null || start is not { } at || string.IsNullOrWhiteSpace(text[bodyStart!.Value..]))
        {
            return null;
        }
        return text[at..];
    }

    private static bool IsHeading(string line) =>
        line.StartsWith(Heading, StringComparison.Ordinal) && !string.IsNullOrWhiteSpace(line[Heading.Length..]);

    /// <summary>Açılış satırıysa çitin karakteri ve uzunluğu; ardından gelen bilgi dizisi (ör. <c>dart</c>) serbesttir.</summary>
    private static (char Mark, int Length)? Opening(string line)
    {
        var trimmed = line.TrimStart();
        if (trimmed.Length == 0 || trimmed[0] is not ('`' or '~'))
        {
            return null;
        }
        var length = Run(trimmed, trimmed[0]);
        return length >= MinFence ? (trimmed[0], length) : null;
    }

    private static bool Closes(string line, char mark, int length)
    {
        var trimmed = line.Trim();
        return trimmed.Length >= length && Run(trimmed, mark) == trimmed.Length;
    }

    private static int Run(string s, char mark)
    {
        var n = 0;
        while (n < s.Length && s[n] == mark)
        {
            n++;
        }
        return n;
    }
}
