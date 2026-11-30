using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Koşunun istem bağlamı. <see cref="RefFeature"/>: madde bir düzeltmeyse düzelttiği madde. <see cref="LastReviewPath"/>: son birleşen
/// işin <c>inceleme.md</c> yolu. <see cref="QualityIssues"/>: maddenin son inceleme işinin <c>Quality.Issues</c>'u.
/// <see cref="HasEarlierReview"/>: maddede daha önce bitmiş inceleme var mı. <see cref="Lessons"/>: geçmiş incelemelerden sabit dersler.
/// </summary>
public sealed record PromptContext(Project Project, Job Job, Feature? Feature, Feature? RefFeature, string? LastReviewPath,
    IReadOnlyList<string> QualityIssues, bool HasEarlierReview, IReadOnlyList<string>? Lessons = null)
{
    public IReadOnlyList<string> Lessons { get; init; } = Lessons ?? [];
}

/// <summary>Ajan koşusunun stdin metni. Maddesiz eski işler ve araştırma/kapsam K4 metnini alır.</summary>
public static class PromptBuilder
{
    public const string StageDirective = "Görevin rol dosyasında tanımlı; çalışma klasöründeki `cikti/` belgelerini oku.";
    public const string PlanDirective = "Kuruluş: mimariyi ve yol haritasını yaz.";

    public static string Build(PromptContext context)
    {
        var job = context.Job;
        var idea = context.Project.Idea;
        switch (job.Stage)
        {
            case Stage.Scope when job.Reason == JobReason.Revise:
                return $"{idea}\n\n{StageDirective}\n\nİlyas kapsam için düzeltme istedi: {job.Note}";
            case Stage.Plan:
                var plan = $"{idea}\n\n{PlanDirective}";
                return job.Reason == JobReason.Revise ? $"{plan}\n\nİlyas plan için düzeltme istedi: {job.Note}" : plan;
        }

        if (job.FeatureSeq is null || context.Feature is not { } feature)
        {
            return $"{idea}\n\n{StageDirective}";
        }

        var folder = Features.Folder(feature);
        var lines = new List<string>();
        switch (job.Stage)
        {
            case Stage.Spec:
                lines.Add($"Sıradaki iş {feature.Seq} ({KindName(feature.Kind)}): {feature.Title}. Özet: {feature.Summary}");
                lines.Add($"İşin klasörü: {folder}");
                lines.Add($"Son inceleme: {context.LastReviewPath ?? "yok"}");
                if (context.RefFeature is { } fixedItem)
                {
                    lines.Add($"Düzeltilen iş: {fixedItem.Seq} ({fixedItem.Title}), klasörü: {Features.Folder(fixedItem)}");
                }
                break;
            case Stage.Develop:
                lines.Add($"İş {feature.Seq}: {feature.Title}");
                lines.Add($"Görev tanımı: {folder}/gorev.md");
                switch (job.Reason)
                {
                    case JobReason.VerifyFix:
                        lines.Add("Koşu türü: doğrulama düzeltmesi");
                        lines.Add($"Rapor: {folder}/dogrulama.md");
                        break;
                    case JobReason.ReviewFix:
                        lines.Add("Koşu türü: inceleme düzeltmesi");
                        lines.Add($"Rapor: {folder}/inceleme.md");
                        lines.Add("Köprünün denetiminde kalanlar:");
                        lines.AddRange(context.QualityIssues.Select(i => $"- {i}"));
                        break;
                    case JobReason.UserFix:
                        lines.Add("Koşu türü: İlyas'ın düzeltme notu");
                        lines.Add($"Not: {job.Note}");
                        lines.Add($"Önceki inceleme: {folder}/inceleme.md");
                        // Doğrulama kurtarmasında (MA-1) not doğrulama raporuna bakar; istem dosya okumaz, sabit yolu verir.
                        lines.Add($"Doğrulama raporu (varsa oku): {folder}/dogrulama.md");
                        break;
                    default:
                        lines.Add("Koşu türü: ilk yazım");
                        break;
                }
                break;
            case Stage.Review:
                lines.Add($"İş {feature.Seq}: {feature.Title}");
                lines.Add($"Görev tanımı: {folder}/gorev.md");
                lines.Add($"Beyan: {folder}/gelistirme.md");
                lines.Add($"Fark: {folder}/degisiklik.patch");
                if (context.HasEarlierReview)
                {
                    lines.Add($"Bu bir düzeltme turu. Önceki rapor: {folder}/inceleme.md");
                }
                break;
            default:
                return $"{idea}\n\n{StageDirective}";
        }
        if (UsesLessons(job) && context.Lessons.Count > 0)
        {
            lines.Add("Geçmiş dersler (önceki incelemelerde tekrar eden bulgular):");
            lines.AddRange(context.Lessons.Select(lesson => $"- {lesson}"));
        }
        return string.Join("\n", lines);
    }

    internal static bool UsesLessons(Job job) =>
        job.Stage == Stage.Spec || (job.Stage == Stage.Develop && job.Reason == JobReason.Initial);

    private static string KindName(FeatureKind kind) => kind switch
    {
        FeatureKind.Fix => "düzeltme",
        FeatureKind.Request => "istek",
        _ => "özellik",
    };
}
