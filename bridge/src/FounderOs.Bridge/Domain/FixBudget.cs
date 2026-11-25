namespace FounderOs.Bridge.Domain;

public enum ReviewOutcome { AutoMerge, Fix, Gate }

/// <summary>Düzeltme turlarının tek sınırı. Saf: işin işlerine bakar, sayaç saklamaz; elle <c>retry</c> bu sayımı sıfırlamaz.</summary>
public static class FixBudget
{
    public const int MaxReviewFixRounds = 2;

    /// <summary>
    /// <paramref name="featureJobs"/>: işin (aynı FeatureSeq) işleri, yeni → eski. Pencere: Reason'ı Initial ya da UserFix olan son
    /// Develop işinden bugüne. Penceredeki Review işlerinden Status Done ve Quality.Passed == false olanlar sayılır.
    /// </summary>
    public static int FailedReviews(IReadOnlyList<Job> featureJobs)
    {
        var windowEnd = featureJobs.ToList().FindIndex(j =>
            j.Stage == Stage.Develop && j.Reason is JobReason.Initial or JobReason.UserFix);
        var window = windowEnd < 0 ? featureJobs : featureJobs.Take(windowEnd + 1);
        return window.Count(j => j.Stage == Stage.Review && j.Status == JobStatus.Done && j.Quality is { Passed: false });
    }

    public static ReviewOutcome Decide(QualityVerdict verdict, int failedReviewsBefore)
    {
        if (verdict.Passed)
        {
            return ReviewOutcome.AutoMerge;
        }
        return verdict.Fixable && failedReviewsBefore < MaxReviewFixRounds ? ReviewOutcome.Fix : ReviewOutcome.Gate;
    }

    /// <summary>İkinci düzeltme turu daha güçlü modelle koşar.</summary>
    public static bool Escalate(int failedReviewsBefore) => failedReviewsBefore >= 1;

    /// <summary>Doğrulama düzeltmesi art arda en çok 1: işin son Develop işinin Reason'ı VerifyFix değilse true.</summary>
    public static bool CanVerifyFix(IReadOnlyList<Job> featureJobs)
    {
        var last = featureJobs.FirstOrDefault(j => j.Stage == Stage.Develop);
        return last is null || last.Reason != JobReason.VerifyFix;
    }
}
