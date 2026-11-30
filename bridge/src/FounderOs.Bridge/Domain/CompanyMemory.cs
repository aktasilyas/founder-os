namespace FounderOs.Bridge.Domain;

public sealed record LessonSource(string ProjectId, int FeatureSeq, IReadOnlyList<string> Issues, DateTimeOffset At);

public static class CompanyMemory
{
    public const int MaxLessons = 5;
    public const int MaxLessonLength = 200;
    public const int MinOccurrences = 2;

    public static IReadOnlyList<string> Lessons(IEnumerable<LessonSource> sources)
    {
        return sources
            .SelectMany(source => source.Issues.Select(issue => new
            {
                source.ProjectId,
                source.FeatureSeq,
                source.At,
                Text = issue.Trim()
            }))
            .Where(issue => issue.Text.Length > 0)
            .GroupBy(issue => IssueKey(issue.Text), StringComparer.Ordinal)
            .Select(group => new
            {
                group.Key,
                Count = group.Select(issue => (issue.ProjectId, issue.FeatureSeq)).Distinct().Count(),
                Latest = group.OrderByDescending(issue => issue.At)
                    .ThenBy(issue => issue.Text, StringComparer.Ordinal)
                    .First()
            })
            .Where(lesson => lesson.Count >= MinOccurrences)
            .OrderByDescending(lesson => lesson.Count)
            .ThenByDescending(lesson => lesson.Latest.At)
            .ThenBy(lesson => lesson.Key, StringComparer.Ordinal)
            .Take(MaxLessons)
            .Select(lesson => lesson.Latest.Text.Length <= MaxLessonLength
                ? lesson.Latest.Text
                : lesson.Latest.Text[..(MaxLessonLength - 1)] + "…")
            .ToArray();
    }

    private static string IssueKey(string text) =>
        string.Join(' ', text.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries)).ToUpperInvariant();
}
