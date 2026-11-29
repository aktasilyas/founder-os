using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Domain.Docs;

/// <summary>
/// Dart test dosyasındaki testlerin metinsel sayımı (F0-5 test azalma kapısı). Saf.
/// Bilinen sınırlar (kapatılmadı): sayım metinseldir; yorum ya da dizgi içindeki <c>test(</c> sayılır, döngüyle üretilen testler bir
/// sayılır, <c>group</c> sayılmaz. Gövdesi boşaltılmış ya da anlamsızlaştırılmış test sayıyı düşürmez ve yakalanmaz. Testi başka
/// dosyaya taşımak eski dosyada azalma olarak görünür ve İlyas'a gelir (kapalı yöne hata).
/// </summary>
public static partial class TestCount
{
    /// <summary><c>test(</c> ve <c>testWidgets(</c> çağrıları; öncesinde Dart ad karakteri (harf, rakam, <c>_</c>, <c>$</c>) olmamalı.</summary>
    [GeneratedRegex(@"(?<![\p{L}\p{N}_$])(?:test|testWidgets)\s*\(")]
    private static partial Regex CallRegex();

    public static int Count(string text) => CallRegex().Count(text);

    /// <summary>
    /// <c>test/</c> altında ve <c>_test.dart</c> ile biten yol (<c>flutter test</c>'in bulduğu dosyalar); <c>\</c> <c>/</c> sayılır,
    /// büyük-küçük harf ayrılmaz (Windows'ta klasör adı harf duyarsız).
    /// </summary>
    public static bool IsTestFile(string path)
    {
        var normalized = path.Replace('\\', '/');
        return normalized.StartsWith("test/", StringComparison.OrdinalIgnoreCase)
            && normalized.EndsWith("_test.dart", StringComparison.OrdinalIgnoreCase);
    }
}
