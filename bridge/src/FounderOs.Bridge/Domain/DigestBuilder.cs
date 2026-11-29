namespace FounderOs.Bridge.Domain;

/// <summary>
/// Özetin sayımları. <see cref="Done"/> ve <see cref="Failed"/>: durumu pencere içinde bu değere geçen işler; <see cref="WaitingGate"/>:
/// şu an kapıda bekleyen işler; <see cref="ActiveProjects"/>: etkin projeler (<see cref="ProjectLimits.IsActive"/>); hedefler ufka göre.
/// </summary>
public sealed record DigestCounts(int Done, int WaitingGate, int Failed, int ActiveProjects,
    int GoalsDay, int GoalsWeek, int GoalsMonth, int GoalsQuarter);

/// <summary>Son 24 saatin özeti (F1-2). <see cref="Lines"/> en çok <see cref="DigestBuilder.MaxLines"/> satırdır.</summary>
public sealed record Digest(DateTimeOffset Since, DateTimeOffset Until, DigestCounts Counts, IReadOnlyList<string> Lines);

/// <summary>Özet satırlarının sabit metin kalıpları.</summary>
public static class DigestText
{
    public const string Quiet = "Son 24 saatte hareket yok.";

    public static string Done(int n) => $"Son 24 saatte {n} iş bitti.";

    public static string WaitingGate(int n) => $"{n} iş kapıda kararını bekliyor.";

    public static string Failed(int n) => $"Son 24 saatte {n} iş başarısız oldu.";

    public static string ActiveProjects(int n) => $"{n} etkin proje var.";

    /// <summary>Yalnız sıfır olmayan ufuklar, gün → üç ay sırasıyla.</summary>
    public static string Goals(IEnumerable<(GoalHorizon Horizon, int Count)> nonZero) =>
        "Etkin hedefler: " + string.Join(", ", nonZero.Select(x => $"{x.Count} {HorizonName(x.Horizon)}")) + ".";

    private static string HorizonName(GoalHorizon h) => h switch
    {
        GoalHorizon.Day => "günlük",
        GoalHorizon.Week => "haftalık",
        GoalHorizon.Month => "aylık",
        GoalHorizon.Quarter => "üç aylık",
        _ => throw new ArgumentOutOfRangeException(nameof(h)),
    };
}

/// <summary>Özet kuralları (saf): pencere ve satırlar. Saat bilmez; şimdi parametre alır.</summary>
public static class DigestBuilder
{
    public static readonly TimeSpan Window = TimeSpan.FromHours(24);

    public const int MaxLines = 5;

    /// <summary>Pencere: (<paramref name="now"/> − 24 saat, <paramref name="now"/>]. Başlangıç anındaki geçiş sayılmaz.</summary>
    public static (DateTimeOffset Since, DateTimeOffset Until) WindowEndingAt(DateTimeOffset now) => (now - Window, now);

    public static Digest Build(DigestCounts counts, DateTimeOffset now)
    {
        ArgumentNullException.ThrowIfNull(counts);
        int[] all = [counts.Done, counts.WaitingGate, counts.Failed, counts.ActiveProjects,
            counts.GoalsDay, counts.GoalsWeek, counts.GoalsMonth, counts.GoalsQuarter];
        if (all.Any(n => n < 0))
        {
            throw new ArgumentOutOfRangeException(nameof(counts), "Sayımlar negatif olamaz.");
        }
        var (since, until) = WindowEndingAt(now);
        return new Digest(since, until, counts, Lines(counts));
    }

    private static IReadOnlyList<string> Lines(DigestCounts c)
    {
        var lines = new List<string>();
        if (c.Done > 0)
        {
            lines.Add(DigestText.Done(c.Done));
        }
        if (c.WaitingGate > 0)
        {
            lines.Add(DigestText.WaitingGate(c.WaitingGate));
        }
        if (c.Failed > 0)
        {
            lines.Add(DigestText.Failed(c.Failed));
        }
        if (c.ActiveProjects > 0)
        {
            lines.Add(DigestText.ActiveProjects(c.ActiveProjects));
        }
        (GoalHorizon, int)[] goals =
            [(GoalHorizon.Day, c.GoalsDay), (GoalHorizon.Week, c.GoalsWeek), (GoalHorizon.Month, c.GoalsMonth), (GoalHorizon.Quarter, c.GoalsQuarter)];
        var nonZero = goals.Where(g => g.Item2 > 0).ToList();
        if (nonZero.Count > 0)
        {
            lines.Add(DigestText.Goals(nonZero));
        }
        return lines.Count == 0 ? [DigestText.Quiet] : [.. lines.Take(MaxLines)];
    }
}
