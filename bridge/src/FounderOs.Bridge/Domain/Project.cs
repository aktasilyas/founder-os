namespace FounderOs.Bridge.Domain;

/// <summary><see cref="ArchivedAt"/> doluysa proje arşivlidir: listede görünmez, zinciri ilerlemez; işleri ve olayları durur.</summary>
public sealed record Project(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt = null);

/// <summary>Sınırların tek kaynağı.</summary>
public static class ProjectLimits
{
    public const int MaxActiveProjects = 2;

    /// <summary>Aktif: arşivsiz ve evresi çalışıyor, karar bekliyor ya da başarısız.</summary>
    public static bool IsActive(ProjectPhase phase) => phase is ProjectPhase.Working or ProjectPhase.AwaitingDecision or ProjectPhase.Failed;
}

public enum ProjectPhase { Working, AwaitingDecision, Stopped, Failed, Merged }

/// <summary>Proje durumu saklanmaz; projenin son işinden türetilir.</summary>
public static class ProjectPhases
{
    public static ProjectPhase Of(Job latest) => latest.Status switch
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
