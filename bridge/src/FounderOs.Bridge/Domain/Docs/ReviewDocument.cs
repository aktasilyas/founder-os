using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

public static partial class ReviewDocuments
{
    [GeneratedRegex(@"^hukum\s*:\s*(.+?)\s*\.?\s*$")]
    private static partial Regex VerdictRegex();

    [GeneratedRegex(@"^-\s*\[(kritik|önemli)\]")]
    private static partial Regex BlockingRegex();

    /// <summary>
    /// "Hüküm: birleştirilebilir" → true; "Hüküm: düzeltme gerekli" → false; satır yoksa ya da değer bunlardan biri değilse null.
    /// Çelişen iki hüküm varsa temkinli okunur: false.
    /// </summary>
    public static bool? Mergeable(string review)
    {
        var mergeable = false;
        var fix = false;
        foreach (var raw in Markdown.Lines(review))
        {
            var match = VerdictRegex().Match(Fold(raw.Trim()));
            if (!match.Success)
            {
                continue;
            }
            switch (match.Groups[1].Value)
            {
                case "birlestirilebilir":
                    mergeable = true;
                    break;
                case "duzeltme gerekli":
                    fix = true;
                    break;
            }
        }
        if (fix)
        {
            return false;
        }
        return mergeable ? true : null;
    }

    /// <summary><c>## Bulgular</c> altında <c>- [kritik]</c> ya da <c>- [önemli]</c> ile başlayan satırların sayısı (harf ve I/İ/ı duyarsız).</summary>
    public static int BlockingFindings(string review) =>
        Markdown.Section(review, "Bulgular").Count(l => BlockingRegex().IsMatch(Markdown.Fold(l)));

    // "Hüküm" anahtarında ü korunur ama ş/ğ/ç de katlanır: değerleri ASCII'ye indirgeriz.
    private static string Fold(string text) =>
        Markdown.Fold(text)
            .Replace('ü', 'u').Replace('ş', 's').Replace('ğ', 'g').Replace('ç', 'c').Replace('ö', 'o');
}
