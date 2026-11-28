using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

/// <summary>Ajan çıktısındaki Markdown belgelerini okuyan küçük yardımcılar. Saf: yalnız metin alır.</summary>
public static partial class Markdown
{
    [GeneratedRegex(@"^(#{1,6})\s*(.*?)\s*$")]
    private static partial Regex HeadingRegex();

    [GeneratedRegex(@"`([^`]*)`")]
    private static partial Regex BacktickRegex();

    /// <summary>Karşılaştırma için katlar: küçük harf, Türkçe I/İ/ı → i.</summary>
    internal static string Fold(string text) =>
        text.Replace('İ', 'i').Replace('I', 'i').Replace('ı', 'i').ToLowerInvariant();

    internal static IEnumerable<string> Lines(string text) => text.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n');

    /// <summary>
    /// <c>## &lt;heading&gt;</c> altındaki dolu satırlar (kırpılmış); aynı ya da üst düzeyli sonraki başlıkta biter. Başlık eşleşmesi
    /// büyük-küçük harf ve Türkçe I/İ/ı duyarsız, sondaki ':' yok sayılır. Çitli kod bloğundaki '#' başlık sayılmaz. Bulunamazsa boş liste.
    /// </summary>
    public static IReadOnlyList<string> Section(string text, string heading)
    {
        var wanted = Fold(heading.Trim().TrimEnd(':').Trim());
        var result = new List<string>();
        var inFence = false;
        var inSection = false;

        foreach (var raw in Lines(text))
        {
            var line = raw.Trim();
            if (line.StartsWith("```", StringComparison.Ordinal) || line.StartsWith("~~~", StringComparison.Ordinal))
            {
                inFence = !inFence;
                if (inSection && line.Length > 0)
                {
                    result.Add(line);
                }
                continue;
            }

            var match = inFence ? null : HeadingRegex().Match(line);
            if (match is { Success: true })
            {
                var level = match.Groups[1].Length;
                if (inSection)
                {
                    if (level <= 2)
                    {
                        break;
                    }
                }
                else if (level == 2 && Fold(match.Groups[2].Value.TrimEnd(':').Trim()) == wanted)
                {
                    inSection = true;
                    continue;
                }
            }

            if (inSection && line.Length > 0)
            {
                result.Add(line);
            }
        }
        return result;
    }

    private const int MinFence = 3;

    /// <summary>
    /// Her satır için kod çiti içinde mi; ve metin biterken çit açık mı kaldı. Açılış ve kapanış satırları çit içi sayılır.
    /// Çit: satır başında (baştaki boşluklardan sonra) en az üç aynı karakter (<c>`</c> ya da <c>~</c>); ardından gelen bilgi
    /// dizisi (ör. <c>dart</c>) serbesttir. Kapanış: aynı karakterden, açılıştan kısa olmayan bir dizi ve ardından yalnız boşluk.
    /// Satır sonundaki <c>\r</c> yok sayılır.
    /// </summary>
    public static (IReadOnlyList<bool> Inside, bool Unclosed) Fences(IReadOnlyList<string> lines)
    {
        var inside = new bool[lines.Count];
        (char Mark, int Length)? fence = null;
        for (var i = 0; i < lines.Count; i++)
        {
            var line = lines[i];
            if (fence is { } open)
            {
                inside[i] = true;
                if (Closes(line, open.Mark, open.Length))
                {
                    fence = null;
                }
            }
            else if (Opening(line) is { } opened)
            {
                inside[i] = true;
                fence = opened;
            }
        }
        return (inside, fence is not null);
    }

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

    /// <summary>Her satırdaki ilk `…` içeriği, kırpılmış; olmayan satır atlanır.</summary>
    public static IReadOnlyList<string> Backticked(IReadOnlyList<string> lines)
    {
        var result = new List<string>();
        foreach (var line in lines)
        {
            var match = BacktickRegex().Match(line);
            if (match.Success)
            {
                var value = match.Groups[1].Value.Trim();
                if (value.Length > 0)
                {
                    result.Add(value);
                }
            }
        }
        return result;
    }
}
