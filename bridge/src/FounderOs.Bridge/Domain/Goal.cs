namespace FounderOs.Bridge.Domain;

/// <summary>Hedefin ufku. Sıra listeleme sırasıdır: gün, hafta, ay, üç ay.</summary>
public enum GoalHorizon
{
    Day,
    Week,
    Month,
    Quarter,
}

/// <summary>Kurucunun bir ufuktaki hedefi. <see cref="ArchivedAt"/> doluysa hedef arşivlenmiştir ve listede görünmez.</summary>
public sealed record Goal(Guid Id, string Title, GoalHorizon Horizon, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt);

public enum GoalTitleError
{
    None,
    Empty,
    TooLong,
}

/// <summary>Hedef kuralları (saf): başlık kırpma ve uzunluk, ufuk ayrıştırma, ufuk başına etkin hedef sınırı.</summary>
public static class Goals
{
    public const int MaxTitleLength = 120;

    public const int MaxActivePerHorizon = 3;

    private static readonly (string Wire, GoalHorizon Horizon)[] Horizons =
    [
        ("day", GoalHorizon.Day),
        ("week", GoalHorizon.Week),
        ("month", GoalHorizon.Month),
        ("quarter", GoalHorizon.Quarter),
    ];

    /// <summary>Yalnız küçük harfli tel adlarını (<c>day</c>, <c>week</c>, <c>month</c>, <c>quarter</c>) kabul eder.</summary>
    public static bool TryParseHorizon(string? value, out GoalHorizon horizon)
    {
        foreach (var (wire, h) in Horizons)
        {
            if (string.Equals(value, wire, StringComparison.Ordinal))
            {
                horizon = h;
                return true;
            }
        }
        horizon = default;
        return false;
    }

    public static string ToWire(GoalHorizon horizon) => Horizons.Single(x => x.Horizon == horizon).Wire;

    /// <summary>Başlığı kırpar; kırpılmış başlık 1–<see cref="MaxTitleLength"/> karakter değilse hatayı döner.</summary>
    public static GoalTitleError NormalizeTitle(string? raw, out string title)
    {
        title = raw?.Trim() ?? "";
        if (title.Length == 0)
        {
            return GoalTitleError.Empty;
        }
        return title.Length > MaxTitleLength ? GoalTitleError.TooLong : GoalTitleError.None;
    }

    /// <summary>Ufukta yeni bir etkin hedefe yer var mı.</summary>
    public static bool HasRoom(int activeInHorizon) => activeInHorizon < MaxActivePerHorizon;
}
