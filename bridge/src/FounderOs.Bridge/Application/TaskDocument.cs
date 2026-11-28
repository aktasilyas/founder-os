namespace FounderOs.Bridge.Application;

/// <summary>
/// Mimarın görev tanımı iletisinden <c>gorev.md</c>'ye yazılacak belgeyi ayırır. Belge, kod çiti (<c>```</c> ya da <c>~~~</c>) dışında,
/// satır başında <c>"# Görev: "</c> ve bir adla başlayan <b>tek</b> satırdan çıktının sonuna dek uzanır; öncesindeki giriş metni atılır.
/// Sıfır ya da birden çok başlık, yalnız çit içindeki başlık ve adı boş başlık reddedilir (<c>null</c>): sınır belirsizse belge yoktur.
/// </summary>
public static class TaskDocument
{
    public const string Heading = "# Görev: ";

    public static string? Extract(string result)
    {
        // Baştaki boşluk ve BOM ne denetimi ne de gorev.md'yi bozar (bugünkü davranış).
        var text = result.TrimStart().TrimStart('﻿').TrimStart();
        int? start = null;
        char? fence = null;
        var pos = 0;
        while (pos < text.Length)
        {
            var end = text.IndexOf('\n', pos);
            var next = end < 0 ? text.Length : end + 1;
            var line = text[pos..(end < 0 ? text.Length : end)].TrimEnd('\r');
            var marker = FenceMarker(line);
            if (fence is null && marker is { } open)
            {
                fence = open;
            }
            else if (fence is { } current && marker == current)
            {
                fence = null;
            }
            else if (fence is null && IsHeading(line))
            {
                if (start is not null)
                {
                    return null;
                }
                start = pos;
            }
            pos = next;
        }
        return start is { } at ? text[at..] : null;
    }

    private static bool IsHeading(string line) =>
        line.StartsWith(Heading, StringComparison.Ordinal) && !string.IsNullOrWhiteSpace(line[Heading.Length..]);

    private static char? FenceMarker(string line)
    {
        var trimmed = line.TrimStart();
        if (trimmed.StartsWith("```", StringComparison.Ordinal))
        {
            return '`';
        }
        if (trimmed.StartsWith("~~~", StringComparison.Ordinal))
        {
            return '~';
        }
        return null;
    }
}
