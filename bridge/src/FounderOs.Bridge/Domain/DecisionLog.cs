using System.Globalization;
using System.Text;
using FounderOs.Bridge.Domain.Docs;

namespace FounderOs.Bridge.Domain;

/// <summary>Projenin <c>cikti/kararlar.md</c> günlüğü: İlyas'ın kapı notları, istekler ve mimarın kararları.</summary>
public static class DecisionLog
{
    /// <summary>
    /// Tarih işin <c>UpdatedAt</c> alanıdır (karar durumu yazıldığı an). Mimarın kararları yalnız geçerli sonuçlardan
    /// (<c>Revised</c> ve <c>Rejected</c> olan eski sürümler atlanır) toplanır. Gün <paramref name="timeZone"/> saatine çevrilerek alınır
    /// (köprünün makinesinin yerel saati; null ise UTC): UTC kayıtta gece yarısına yakın karar önceki güne düşmez.
    /// </summary>
    public static string Render(IReadOnlyList<Job> oldestFirst, IReadOnlyList<Feature> features, TimeZoneInfo? timeZone = null)
    {
        var zone = timeZone ?? TimeZoneInfo.Utc;
        var sb = new StringBuilder();
        sb.Append("# Kararlar\n\n## İlyas'ın notları\n");
        AppendLines(sb, oldestFirst
            .Where(j => !string.IsNullOrWhiteSpace(j.DecisionNote) && Verdict(j.Status) is not null && Gate(j.Stage) is not null)
            .Select(j => $"- {TimeZoneInfo.ConvertTime(j.UpdatedAt, zone).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)} · {Gate(j.Stage)} · {Verdict(j.Status)}: {OneLine(j.DecisionNote!)}"));

        sb.Append("\n## İstekler\n");
        AppendLines(sb, features
            .Where(f => f.Kind is FeatureKind.Fix or FeatureKind.Request)
            .OrderBy(f => f.Seq)
            .Select(f => $"- {f.Seq} ({(f.Kind == FeatureKind.Fix ? "düzeltme" : "istek")}): {OneLine(f.Summary)}"));

        sb.Append("\n## Mimarın kararları\n");
        var blocks = new List<string>();
        foreach (var job in oldestFirst.Where(j => j.Stage is Stage.Plan or Stage.Spec && j.Result is not null
                     && j.Status is not (JobStatus.Revised or JobStatus.Rejected)))
        {
            var decisions = Markdown.Section(job.Result!, "Kararlar").Where(l => l.TrimEnd('.') != "Yok").ToList();
            if (decisions.Count == 0)
            {
                continue;
            }
            var title = job.Stage == Stage.Plan
                ? "Kuruluş"
                : $"Görev {job.FeatureSeq}: {features.FirstOrDefault(f => f.Seq == job.FeatureSeq)?.Title}".TrimEnd(' ', ':');
            blocks.Add($"### {title}\n{string.Join("\n", decisions)}\n");
        }
        sb.Append(blocks.Count == 0 ? "Yok\n" : string.Join("\n", blocks));
        return sb.ToString();
    }

    private static void AppendLines(StringBuilder sb, IEnumerable<string> lines)
    {
        var any = false;
        foreach (var line in lines)
        {
            sb.Append(line).Append('\n');
            any = true;
        }
        if (!any)
        {
            sb.Append("Yok\n");
        }
    }

    private static string OneLine(string text) => string.Join(' ', text.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));

    private static string? Gate(Stage stage) => stage switch
    {
        Stage.Scope => "kapsam",
        Stage.Plan => "plan",
        Stage.Review => "birlestirme",
        _ => null,
    };

    private static string? Verdict(JobStatus status) => status switch
    {
        JobStatus.Approved => "onay",
        JobStatus.Revised => "düzelt",
        JobStatus.Rejected => "ret",
        _ => null,
    };
}
