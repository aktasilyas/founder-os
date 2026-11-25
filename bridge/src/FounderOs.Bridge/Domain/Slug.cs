using System.Text;

namespace FounderOs.Bridge.Domain;

public static class Slug
{
    private const int MaxLength = 30;

    /// <summary>
    /// Küçük harf; ç→c ğ→g ı→i İ→i ö→o ş→s ü→u; a-z ve 0-9 dışındaki her dizi tek '-'; baştaki ve sondaki '-' atılır;
    /// en çok 30 karakter; boşsa "is".
    /// </summary>
    public static string Of(string title)
    {
        var sb = new StringBuilder();
        var pendingDash = false;
        foreach (var raw in title)
        {
            var c = Fold(raw);
            if (c is (>= 'a' and <= 'z') or (>= '0' and <= '9'))
            {
                if (pendingDash && sb.Length > 0)
                {
                    sb.Append('-');
                }
                pendingDash = false;
                sb.Append(c);
            }
            else
            {
                pendingDash = true;
            }
        }
        var slug = sb.Length > MaxLength ? sb.ToString(0, MaxLength) : sb.ToString();
        slug = slug.TrimEnd('-');
        return slug.Length == 0 ? "is" : slug;
    }

    private static char Fold(char c) => c switch
    {
        'ç' or 'Ç' => 'c',
        'ğ' or 'Ğ' => 'g',
        'ı' or 'İ' or 'I' => 'i',
        'ö' or 'Ö' => 'o',
        'ş' or 'Ş' => 's',
        'ü' or 'Ü' => 'u',
        _ => char.ToLowerInvariant(c),
    };
}
