using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class DigestBuilderTests
{
    private static readonly DateTimeOffset Now = new(2026, 11, 30, 9, 0, 0, TimeSpan.Zero);

    private static DigestCounts C(int done = 0, int gate = 0, int failed = 0, int active = 0, int day = 0, int week = 0, int month = 0, int quarter = 0) =>
        new(done, gate, failed, active, day, week, month, quarter);

    public static TheoryData<DigestCounts, string[]> Cases => new()
    {
        { C(), ["Son 24 saatte hareket yok."] },
        { C(done: 1), ["Son 24 saatte 1 iş bitti."] },
        { C(gate: 2), ["2 iş kapıda kararını bekliyor."] },
        { C(failed: 3), ["Son 24 saatte 3 iş başarısız oldu."] },
        { C(active: 1), ["1 etkin proje var."] },
        { C(week: 2), ["Etkin hedefler: 2 haftalık."] },
        { C(day: 1, quarter: 3), ["Etkin hedefler: 1 günlük, 3 üç aylık."] },
        { C(failed: 1, done: 4), ["Son 24 saatte 4 iş bitti.", "Son 24 saatte 1 iş başarısız oldu."] },
        {
            C(done: 4, gate: 1, failed: 2, active: 2, day: 1, week: 2, month: 3, quarter: 1),
            [
                "Son 24 saatte 4 iş bitti.",
                "1 iş kapıda kararını bekliyor.",
                "Son 24 saatte 2 iş başarısız oldu.",
                "2 etkin proje var.",
                "Etkin hedefler: 1 günlük, 2 haftalık, 3 aylık, 1 üç aylık.",
            ]
        },
    };

    [Theory]
    [MemberData(nameof(Cases))]
    public void Lines_follow_the_fixed_order_and_skip_zero_items(DigestCounts counts, string[] expected)
    {
        var digest = DigestBuilder.Build(counts, Now);

        Assert.Equal(expected, digest.Lines);
        Assert.Same(counts, digest.Counts);
    }

    [Fact]
    public void All_filled_gives_at_most_five_lines()
    {
        var digest = DigestBuilder.Build(C(9, 9, 9, 9, 9, 9, 9, 9), Now);

        Assert.Equal(DigestBuilder.MaxLines, digest.Lines.Count);
        Assert.Equal(5, DigestBuilder.MaxLines);
    }

    [Fact]
    public void Window_is_the_24_hours_ending_now()
    {
        var digest = DigestBuilder.Build(C(), Now);

        Assert.Equal(Now, digest.Until);
        Assert.Equal(Now.AddHours(-24), digest.Since);
        Assert.Equal((Now.AddHours(-24), Now), DigestBuilder.WindowEndingAt(Now));
    }

    [Fact]
    public void Negative_counts_are_rejected()
    {
        Assert.Throws<ArgumentOutOfRangeException>(() => DigestBuilder.Build(C(failed: -1), Now));
    }
}
