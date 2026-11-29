using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class GoalTests
{
    [Theory]
    [InlineData("day", GoalHorizon.Day)]
    [InlineData("week", GoalHorizon.Week)]
    [InlineData("month", GoalHorizon.Month)]
    [InlineData("quarter", GoalHorizon.Quarter)]
    public void Parses_and_writes_the_four_horizons(string wire, GoalHorizon expected)
    {
        Assert.True(Goals.TryParseHorizon(wire, out var horizon));
        Assert.Equal(expected, horizon);
        Assert.Equal(wire, Goals.ToWire(horizon));
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("Day")]
    [InlineData("WEEK")]
    [InlineData(" day")]
    [InlineData("year")]
    [InlineData("gun")]
    [InlineData("0")]
    public void Rejects_unknown_horizons(string? wire)
    {
        Assert.False(Goals.TryParseHorizon(wire, out _));
    }

    [Theory]
    [InlineData("Satış sayfasını yayınla", "Satış sayfasını yayınla")]
    [InlineData("  İlk müşteri görüşmesi \n", "İlk müşteri görüşmesi")]
    [InlineData("a", "a")]
    public void Trims_valid_titles(string raw, string expected)
    {
        Assert.Equal(GoalTitleError.None, Goals.NormalizeTitle(raw, out var title));
        Assert.Equal(expected, title);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    [InlineData("\t\n")]
    public void Rejects_empty_titles(string? raw)
    {
        Assert.Equal(GoalTitleError.Empty, Goals.NormalizeTitle(raw, out _));
    }

    [Fact]
    public void Title_length_limit_is_120_after_trimming()
    {
        var max = new string('ş', Goals.MaxTitleLength);

        Assert.Equal(120, Goals.MaxTitleLength);
        Assert.Equal(GoalTitleError.None, Goals.NormalizeTitle("  " + max + "  ", out var title));
        Assert.Equal(max, title);
        Assert.Equal(GoalTitleError.TooLong, Goals.NormalizeTitle(max + "x", out _));
    }

    [Theory]
    [InlineData(0, true)]
    [InlineData(2, true)]
    [InlineData(3, false)]
    [InlineData(4, false)]
    public void Each_horizon_holds_at_most_three_active_goals(int active, bool hasRoom)
    {
        Assert.Equal(3, Goals.MaxActivePerHorizon);
        Assert.Equal(hasRoom, Goals.HasRoom(active));
    }

    [Fact]
    public void Horizon_order_is_day_week_month_quarter()
    {
        Assert.Equal([GoalHorizon.Day, GoalHorizon.Week, GoalHorizon.Month, GoalHorizon.Quarter],
            Enum.GetValues<GoalHorizon>().OrderBy(h => h));
    }
}
