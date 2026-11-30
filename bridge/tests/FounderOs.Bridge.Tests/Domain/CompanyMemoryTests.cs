using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public sealed class CompanyMemoryTests
{
    private static readonly DateTimeOffset T0 = new(2026, 11, 30, 9, 0, 0, TimeSpan.Zero);

    private static LessonSource Source(string projectId, int featureSeq, int minutes, params string[] issues) =>
        new(projectId, featureSeq, issues, T0.AddMinutes(minutes));

    [Fact]
    public void Lessons_is_empty_without_sources()
    {
        Assert.Empty(CompanyMemory.Lessons([]));
    }

    [Fact]
    public void Lessons_counts_repeated_findings_in_the_same_feature_once()
    {
        Assert.Empty(CompanyMemory.Lessons([
            Source("p", 1, 0, "Missing test", "Missing test"),
            Source("p", 1, 1, "Missing test")
        ]));
    }

    [Fact]
    public void Lessons_returns_a_finding_seen_in_three_distinct_project_and_feature_pairs()
    {
        Assert.Equal(["Missing test"], CompanyMemory.Lessons([
            Source("p", 1, 0, "Missing test", "Only once"),
            Source("p", 2, 1, "Missing test"),
            Source("q", 1, 2, "Missing test")
        ]));
    }

    [Fact]
    public void Lessons_normalizes_case_and_whitespace_but_displays_the_latest_trimmed_text()
    {
        Assert.Equal(["Missing\t  TEST"], CompanyMemory.Lessons([
            Source("p", 1, 2, "  Missing\t  TEST \r\n"),
            Source("p", 2, 0, " \tmissing test "),
            Source("p", 2, 1, "MISSING\u00a0test")
        ]));
    }

    [Fact]
    public void Lessons_ignores_blank_findings()
    {
        Assert.Empty(CompanyMemory.Lessons([
            Source("p", 1, 0, "", " \t"),
            Source("p", 2, 1, " ", "\r\n\u00a0")
        ]));
    }

    [Fact]
    public void Lessons_orders_by_frequency_then_recency_then_ordinal_key()
    {
        LessonSource[] sources =
        [
            Source("p", 1, 0, "Frequent", "Zulu", "bravo", "alpha"),
            Source("p", 2, 1, "Frequent", "Alpha", "Bravo"),
            Source("p", 3, 2, "Frequent"),
            Source("p", 4, 3, "Zulu")
        ];

        string[] expected = ["Frequent", "Zulu", "Alpha", "Bravo"];
        Assert.Equal(expected, CompanyMemory.Lessons(sources));
        Assert.Equal(expected, CompanyMemory.Lessons(sources.Reverse()));
    }

    [Fact]
    public void Lessons_chooses_the_ordinal_first_display_text_when_latest_timestamps_match()
    {
        LessonSource[] sources = [Source("p", 1, 0, "missing test"), Source("p", 2, 0, "Missing test")];

        Assert.Equal(["Missing test"], CompanyMemory.Lessons(sources));
        Assert.Equal(["Missing test"], CompanyMemory.Lessons(sources.Reverse()));
    }

    [Theory]
    [InlineData(200)]
    [InlineData(201)]
    public void Lessons_truncates_only_text_longer_than_200_characters(int length)
    {
        var text = new string('a', length - 2) + "bc";
        var latest = text.ToUpperInvariant();
        var expected = length == 200 ? latest : latest[..199] + "…";

        Assert.Equal([expected], CompanyMemory.Lessons([
            Source("p", 1, 0, text),
            Source("p", 2, 1, $"  {latest}  ")
        ]));
    }

    [Fact]
    public void Lessons_returns_only_the_first_five_ranked_findings()
    {
        string[] issues = ["Foxtrot", "Echo", "Delta", "Charlie", "Bravo", "Alpha"];

        Assert.Equal(["Foxtrot", "Alpha", "Bravo", "Charlie", "Delta"], CompanyMemory.Lessons([
            Source("p", 1, 0, issues),
            Source("p", 2, 1, issues),
            Source("p", 3, 2, "Foxtrot")
        ]));
    }
}
