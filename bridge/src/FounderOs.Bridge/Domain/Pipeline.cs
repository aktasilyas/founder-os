namespace FounderOs.Bridge.Domain;

/// <summary>Zincirin sıradaki adımı. <see cref="Escalate"/>: düzeltme turu daha güçlü modelle koşar.</summary>
public sealed record NextStep(Stage Stage, int? FeatureSeq, JobReason Reason, string? Note, bool Escalate);

/// <summary>Aşama zinciri: projenin iş geçmişi ve yol haritası sıradaki adımı belirler.</summary>
public static class Pipeline
{
    /// <summary>
    /// <paramref name="jobs"/>: projenin işleri, yeni → eski. Sıradaki adım; yoksa null. Son işe (<c>L</c>) bakar:
    /// Research+Done→Scope; Scope+Approved→Plan; Scope/Plan+Revised→aynı aşama (Revise, not); Plan+Approved→ilk bekleyen maddenin Spec'i;
    /// Spec+Done→Develop; Develop+Done→Verify; Verify+Done→Review; Verify+Failed→düzeltilebilir ve hak varsa Develop (VerifyFix);
    /// Review+Done→eşik geçtiyse Merge, değilse Develop (ReviewFix); Review+Approved→Merge; Review+Revised→Develop (UserFix, not);
    /// Merge+Done→sıradaki bekleyen maddenin Spec'i. Son işi düşmüş ya da durdurulmuş madde yol haritasından çıkarılmışsa
    /// (<see cref="Skipped"/>) düzeltme kuralına bakılmadan sıradaki bekleyen maddenin Spec'i.
    /// Maddesiz eski (K4) develop/verify/review/merge işleri K4 zincirini izler.
    /// </summary>
    public static NextStep? Next(IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features)
    {
        if (jobs.Count == 0)
        {
            return null;
        }
        var last = jobs[0];
        if (last.FeatureSeq is not { } seq)
        {
            return last.Stage is Stage.Develop or Stage.Verify or Stage.Review or Stage.Merge ? Legacy(last) : Setup(last, jobs, features);
        }

        if (Skipped(last, features))
        {
            return NextSpec(jobs, features);
        }

        switch (last.Stage, last.Status)
        {
            case (Stage.Spec, JobStatus.Done):
                return Step(Stage.Develop, seq);
            case (Stage.Develop, JobStatus.Done):
                return Step(Stage.Verify, seq);
            case (Stage.Verify, JobStatus.Done):
                return Step(Stage.Review, seq);
            case (Stage.Verify, JobStatus.Failed):
                return last.Quality is { Fixable: true } && FixBudget.CanVerifyFix(Of(jobs, seq))
                    ? Step(Stage.Develop, seq, JobReason.VerifyFix)
                    : null;
            case (Stage.Review, JobStatus.Done):
                if (last.Quality is not { } quality)
                {
                    return null;
                }
                // Son inceleme de sayıldığı için eksi bir: o, bu turdan önceki başarısızlıkların sayısıdır.
                return quality.Passed
                    ? Step(Stage.Merge, seq)
                    : Step(Stage.Develop, seq, JobReason.ReviewFix, escalate: FixBudget.Escalate(FixBudget.FailedReviews(Of(jobs, seq)) - 1));
            case (Stage.Review, JobStatus.Approved):
                return Step(Stage.Merge, seq);
            case (Stage.Review, JobStatus.Revised):
                return Step(Stage.Develop, seq, JobReason.UserFix, last.DecisionNote);
            case (Stage.Merge, JobStatus.Done):
                return NextSpec(jobs, features);
            default:
                return null;
        }
    }

    /// <summary>Kurucu takılan maddeyi atladı mı: projenin son işi düşmüş ya da durdurulmuş ve maddesi çıkarılmış.</summary>
    public static bool Skipped(Job last, IReadOnlyList<Feature> features) =>
        last is { Status: JobStatus.Failed or JobStatus.Cancelled, FeatureSeq: { } seq }
        && features.Any(f => f.Seq == seq && f.DroppedAt is not null);

    /// <summary>Kuruluş: araştırma, kapsam, plan (maddesiz işler).</summary>
    private static NextStep? Setup(Job last, IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features) => (last.Stage, last.Status) switch
    {
        (Stage.Research, JobStatus.Done) => Step(Stage.Scope, null),
        (Stage.Scope, JobStatus.Approved) => Step(Stage.Plan, null),
        (Stage.Scope or Stage.Plan, JobStatus.Revised) => Step(last.Stage, null, JobReason.Revise, last.DecisionNote),
        (Stage.Plan, JobStatus.Approved) => NextSpec(jobs, features),
        _ => null,
    };

    /// <summary>K4 zinciri: Develop+Done→Verify; Verify+Done→Review; Review+Approved→Merge; diğerleri null.</summary>
    private static NextStep? Legacy(Job last) => (last.Stage, last.Status) switch
    {
        (Stage.Develop, JobStatus.Done) => Step(Stage.Verify, null),
        (Stage.Verify, JobStatus.Done) => Step(Stage.Review, null),
        (Stage.Review, JobStatus.Approved) => Step(Stage.Merge, null),
        _ => null,
    };

    private static NextStep? NextSpec(IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features) =>
        Features.NextPending(features, jobs) is { } next ? Step(Stage.Spec, next.Seq) : null;

    private static List<Job> Of(IReadOnlyList<Job> jobs, int seq) => jobs.Where(j => j.FeatureSeq == seq).ToList();

    private static NextStep Step(Stage stage, int? seq, JobReason reason = JobReason.Initial, string? note = null, bool escalate = false) =>
        new(stage, seq, reason, note, escalate);
}
