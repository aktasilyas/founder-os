using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Api;

public sealed record CreateProjectRequest(string? Id, string? Name, string? Idea);

public sealed record DecisionRequest(bool? Approve, string? Note);

public sealed record ErrorResponse(string Error);

/// <summary>
/// Proje özeti (<c>GET /api/projects</c>). Durum saklanmaz, son işten türetilir: <see cref="Phase"/> ve <see cref="Stage"/>
/// son işin; <see cref="Gate"/> karar bekleniyorsa kapının adı; <see cref="Branch"/> son geliştirme işinin dalı.
/// </summary>
public sealed record ProjectSummary(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch);

/// <summary>Proje ayrıntısı (<c>GET /api/projects/{id}</c>): özet + işler, eski → yeni.</summary>
public sealed record ProjectDetail(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch, IReadOnlyList<Job> Jobs)
{
    /// <param name="newestFirst">Projenin işleri, yeni → eski (<see cref="IJobStore.ListAsync"/> sırası).</param>
    public static ProjectDetail Of(Project project, IReadOnlyList<Job> newestFirst)
    {
        var latest = newestFirst.Count > 0 ? newestFirst[0] : null;
        return new ProjectDetail(project.Id, project.Name, project.Idea, project.CreatedAt, project.ArchivedAt,
            latest is null ? null : ProjectPhases.Of(latest),
            latest?.Stage,
            latest is { Status: JobStatus.WaitingGate } ? StageProfiles.Of(latest.Stage).Gate : null,
            JobWorker.LatestDevelopBranch(newestFirst),
            [.. newestFirst.Reverse()]);
    }

    public ProjectSummary ToSummary() => new(Id, Name, Idea, CreatedAt, ArchivedAt, Phase, Stage, Gate, Branch);
}

public static class ApiMessages
{
    public const int MaxInputLength = 8000;
    public const int MaxNameLength = 80;
    public const string EmptyBody = "İstek gövdesi boş olamaz.";
    public const string InvalidProject = "Proje kimliği geçersiz.";
    public const string EmptyName = "Proje adı boş olamaz.";
    public const string NameTooLong = "Proje adı en çok 80 karakter olabilir.";
    public const string EmptyInput = "Fikir metni boş olamaz.";
    public const string InputTooLong = "Fikir metni en çok 8000 karakter olabilir.";
    public const string ProjectExists = "Bu kimlikle bir proje zaten var.";
    public const string FolderExists = ProjectScaffolder.FolderExistsMessage;
    public const string ScaffoldFailed = "Proje klasörü kurulamadı";
    public const string ProjectNotFound = "Proje bulunamadı.";
    public const string ProjectBusy = "Projenin süren işi var; önce iptal et.";
    public const string JobNotFound = "İş bulunamadı.";
    public const string MissingDecision = "Karar (approve) belirtilmeli.";
    public const string EmptyRejectionNote = "Ret gerekçesi boş olamaz.";
    public const string NotWaitingDecision = "Bu iş karar beklemiyor.";
    public const string NotCancellable = "Bu iş iptal edilemez.";
    public const string NotRetryable = "Bu iş yeniden denenemez.";
    public const string DirtyTree = "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et.";
    public const string JobCreationRemoved = "İş doğrudan açılamaz; proje oluşturun (POST /api/projects).";
}
