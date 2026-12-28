namespace FounderOs.Bridge.Domain;

public sealed record LessonSource(string ProjectId, int FeatureSeq, IReadOnlyList<string> Issues, DateTimeOffset At);

/// <summary>Dersi doğuran madde.</summary>
public sealed record LessonOrigin(string ProjectId, int FeatureSeq);

/// <summary>Ders ve kaynakları; kaynaklar son görülme zamanına göre yeniden eskiye dizilir ve tekildir.</summary>
public sealed record Lesson(string Text, IReadOnlyList<LessonOrigin> Origins);

public static class CompanyMemory
{
    public const int MaxLessons = 5;
    public const int MaxLessonLength = 200;
    public const int MinOccurrences = 2;

    /// <summary>Telefon, köprünün ham olay metnini bu uzunlukta keser.</summary>
    public const int MaxOriginLineLength = 80;

    public static IReadOnlyList<string> Lessons(IEnumerable<LessonSource> sources) =>
        LessonsWithOrigins(sources).Select(lesson => lesson.Text).ToArray();

    public static IReadOnlyList<Lesson> LessonsWithOrigins(IEnumerable<LessonSource> sources)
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
                Origins = group.GroupBy(issue => new LessonOrigin(issue.ProjectId, issue.FeatureSeq))
                    .OrderByDescending(origin => origin.Max(issue => issue.At))
                    .ThenBy(origin => origin.Key.ProjectId, StringComparer.Ordinal)
                    .ThenBy(origin => origin.Key.FeatureSeq)
                    .Select(origin => origin.Key)
                    .ToArray(),
                Latest = group.OrderByDescending(issue => issue.At)
                    .ThenBy(issue => issue.Text, StringComparer.Ordinal)
                    .First()
            })
            .Where(lesson => lesson.Origins.Length >= MinOccurrences)
            .OrderByDescending(lesson => lesson.Origins.Length)
            .ThenByDescending(lesson => lesson.Latest.At)
            .ThenBy(lesson => lesson.Key, StringComparer.Ordinal)
            .Take(MaxLessons)
            .Select(lesson => new Lesson(
                lesson.Latest.Text.Length <= MaxLessonLength
                    ? lesson.Latest.Text
                    : lesson.Latest.Text[..(MaxLessonLength - 1)] + "…",
                lesson.Origins))
            .ToArray();
    }

    /// <summary>
    /// <c>Kaynak: proje madde 1, proje madde 2</c>. <see cref="MaxOriginLineLength"/> içine sığmayan maddeler sayıyla
    /// yazılır; en az bir madde her zaman yazılır.
    /// </summary>
    public static string OriginLine(IReadOnlyList<LessonOrigin> origins)
    {
        for (var shown = origins.Count; ; shown--)
        {
            var line = "Kaynak: " + string.Join(", ", origins.Take(shown).Select(origin => $"{origin.ProjectId} madde {origin.FeatureSeq}"));
            if (shown < origins.Count)
            {
                line += $" ve {origins.Count - shown} madde daha";
            }
            if (line.Length <= MaxOriginLineLength || shown <= 1)
            {
                return line;
            }
        }
    }

    private static string IssueKey(string text) =>
        string.Join(' ', text.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries)).ToUpperInvariant();
}
