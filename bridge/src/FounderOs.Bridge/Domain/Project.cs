namespace FounderOs.Bridge.Domain;

/// <summary><see cref="ArchivedAt"/> doluysa proje arşivlidir: listede görünmez, zinciri ilerlemez; işleri ve olayları durur.</summary>
public sealed record Project(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt = null,
    string? SourceIdeaId = null);

/// <summary>Sınırların tek kaynağı.</summary>
public static class ProjectLimits
{
    public const int MaxActiveProjects = 2;

    /// <summary>Aktif: arşivsiz ve evresi çalışıyor, karar bekliyor ya da başarısız.</summary>
    public static bool IsActive(ProjectPhase phase) => phase is ProjectPhase.Working or ProjectPhase.AwaitingDecision or ProjectPhase.Failed;
}

public enum ProjectPhase { Working, AwaitingDecision, Stopped, Failed, Merged }

/// <summary>Proje durumu saklanmaz; projenin iş geçmişinden ve yol haritasından türetilir.</summary>
public static class ProjectPhases
{
    /// <summary>
    /// <paramref name="jobs"/>: yeni → eski, boş olamaz. <see cref="Pipeline.Next"/> bir adım veriyorsa Working (sıradaki iş henüz
    /// oluşmamış ara an); vermiyorsa son işin durumuna göre. Takılan son madde çıkarılmışsa (<see cref="Pipeline.Skipped"/>)
    /// birleşmiş madde varsa Merged, yoksa Failed.
    /// </summary>
    public static ProjectPhase Of(IReadOnlyList<Job> jobs, IReadOnlyList<Feature> features)
    {
        if (jobs.Count == 0)
        {
            throw new ArgumentException("Projenin işi yok.", nameof(jobs));
        }
        if (Pipeline.Next(jobs, features) is not null)
        {
            return ProjectPhase.Working;
        }
        return Pipeline.Skipped(jobs[0], features) && features.Any(f => Features.StateOf(f, jobs) == FeatureState.Merged)
            ? ProjectPhase.Merged
            : OfLatest(jobs[0]);
    }

    private static ProjectPhase OfLatest(Job latest) => latest.Status switch
    {
        JobStatus.Queued or JobStatus.Running or JobStatus.Revised => ProjectPhase.Working,
        JobStatus.WaitingGate => ProjectPhase.AwaitingDecision,
        JobStatus.Rejected => ProjectPhase.Stopped,
        JobStatus.Failed or JobStatus.Cancelled => ProjectPhase.Failed,
        JobStatus.Done when latest.Stage == Stage.Merge => ProjectPhase.Merged,
        // Sıradaki iş henüz oluşmamış ara an.
        JobStatus.Done or JobStatus.Approved => ProjectPhase.Working,
        _ => throw new ArgumentOutOfRangeException(nameof(latest), latest.Status, "Bilinmeyen iş durumu."),
    };
}
