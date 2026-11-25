using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public sealed class DecisionLogTests
{
    private static readonly DateTimeOffset T0 = new(2026, 11, 26, 9, 0, 0, TimeSpan.Zero);

    private static Job J(Stage stage, JobStatus status, string? note = null, string? result = null, int? seq = null, int day = 0) =>
        new(Guid.NewGuid(), "p", stage, "", status, null, result, null, note, T0.AddDays(day), T0.AddDays(day).AddHours(1), FeatureSeq: seq);

    private static Feature F(int seq, FeatureKind kind, string title, string summary) =>
        new("p", seq, kind, title, summary, null, T0, null);

    [Fact]
    public void Empty_input_renders_three_sections_with_none()
    {
        var text = DecisionLog.Render([], []);

        Assert.Equal(
            "# Kararlar\n\n## İlyas'ın notları\nYok\n\n## İstekler\nYok\n\n## Mimarın kararları\nYok\n",
            text);
    }

    [Fact]
    public void Renders_notes_requests_and_architect_decisions()
    {
        var plan = "# Mimari\n\n## Kararlar\n- ChangeNotifier: paket gerekmez\n- Dosya deposu: test kolay\n\n## İtirazlar\nYok\n\n# Yol haritası\n";
        var spec = "# Görev: Not silme\n\n## Kararlar\n- Geri al SnackBar ile: tek dokunuş\n\n## İtirazlar\nYok\n";
        var jobs = new[]
        {
            J(Stage.Scope, JobStatus.Approved, "kapsam tamam", day: 0),
            J(Stage.Plan, JobStatus.Approved, "sırayı değiştir\nikinci satır  \n  üçüncü", result: plan, day: 1),
            J(Stage.Spec, JobStatus.Done, result: spec, seq: 2, day: 2),
            J(Stage.Review, JobStatus.Revised, "testi düzelt", seq: 2, day: 3),
            J(Stage.Review, JobStatus.Rejected, "olmaz", seq: 2, day: 4),
            J(Stage.Develop, JobStatus.Done, seq: 2, day: 4),
        };
        var features = new[]
        {
            F(1, FeatureKind.Feature, "Not ekleme", "x"),
            F(2, FeatureKind.Feature, "Not silme", "y"),
            F(3, FeatureKind.Fix, "Çökme", "Ekle düğmesi çöküyor"),
            F(4, FeatureKind.Request, "Koyu tema", "Koyu tema olsun"),
        };

        var text = DecisionLog.Render(jobs, features);

        Assert.Equal(
            "# Kararlar\n\n" +
            "## İlyas'ın notları\n" +
            "- 2026-11-26 · kapsam · onay: kapsam tamam\n" +
            "- 2026-11-27 · plan · onay: sırayı değiştir ikinci satır üçüncü\n" +
            "- 2026-11-29 · birlestirme · düzelt: testi düzelt\n" +
            "- 2026-11-30 · birlestirme · ret: olmaz\n\n" +
            "## İstekler\n" +
            "- 3 (düzeltme): Ekle düğmesi çöküyor\n" +
            "- 4 (istek): Koyu tema olsun\n\n" +
            "## Mimarın kararları\n" +
            "### Kuruluş\n" +
            "- ChangeNotifier: paket gerekmez\n" +
            "- Dosya deposu: test kolay\n\n" +
            "### Görev 2: Not silme\n" +
            "- Geri al SnackBar ile: tek dokunuş\n",
            text);
    }

    [Fact]
    public void None_lines_and_superseded_architect_jobs_are_skipped()
    {
        var yok = "## Kararlar\nYok\n";
        var old = "## Kararlar\n- eski: eski\n";
        var jobs = new[]
        {
            J(Stage.Plan, JobStatus.Revised, result: old, day: 0),
            J(Stage.Plan, JobStatus.WaitingGate, result: yok, day: 1),
            J(Stage.Spec, JobStatus.Done, result: yok, seq: 1, day: 2),
            J(Stage.Spec, JobStatus.Failed, day: 3, seq: 2),
        };

        var text = DecisionLog.Render(jobs, [F(1, FeatureKind.Feature, "A", "b")]);

        Assert.EndsWith("## Mimarın kararları\nYok\n", text);
        Assert.DoesNotContain("eski", text);
    }

    [Fact]
    public void Jobs_with_a_note_but_no_decision_status_are_not_listed()
    {
        var text = DecisionLog.Render([J(Stage.Develop, JobStatus.Failed, "not")], []);

        Assert.Contains("## İlyas'ın notları\nYok\n", text);
    }

    [Fact]
    public void Note_date_is_taken_in_the_given_time_zone()
    {
        var at = new DateTimeOffset(2026, 11, 26, 22, 30, 0, TimeSpan.Zero);
        var job = new Job(Guid.NewGuid(), "p", Stage.Scope, "", JobStatus.Approved, null, null, null, "tamam", at, at);
        var plus3 = TimeZoneInfo.CreateCustomTimeZone("plus3", TimeSpan.FromHours(3), "plus3", "plus3");

        Assert.Contains("- 2026-11-27 · kapsam · onay: tamam\n", DecisionLog.Render([job], [], plus3));
        Assert.Contains("- 2026-11-26 · kapsam · onay: tamam\n", DecisionLog.Render([job], [], TimeZoneInfo.Utc));
    }
}
