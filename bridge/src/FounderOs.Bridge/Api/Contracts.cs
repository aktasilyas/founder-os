using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Api;

public sealed record CreateProjectRequest(string? Id, string? Name, string? Idea, string? OverrideReason = null);

public sealed record PairRequest(string? Code);

public sealed record PairResponse(string Token);

public sealed record ActiveProject(string Id, string Name);

/// <summary>Aktif proje sınırı aşıldı (<c>409</c>); <see cref="Active"/> sınırı dolduran projeler.</summary>
public sealed record ActiveLimitResponse(string Error, string Rule, IReadOnlyList<ActiveProject> Active);

/// <summary>Kapı kararı. <see cref="Action"/> (<c>approve</c> | <c>revise</c> | <c>reject</c>) varsa o geçerli; yoksa eski istemcinin <see cref="Approve"/> bool'u.</summary>
public sealed record DecisionRequest(bool? Approve, string? Note, string? Action = null);

public sealed record ErrorResponse(string Error);

/// <summary>Kural kodlu hata: <see cref="Rule"/> istemcinin makine okunur ayrımı.</summary>
public sealed record RuleErrorResponse(string Error, string Rule);

/// <summary>
/// Proje özeti (<c>GET /api/projects</c>). Durum saklanmaz, son işten türetilir: <see cref="Phase"/> ve <see cref="Stage"/>
/// son işin; <see cref="Gate"/> karar bekleniyorsa kapının adı; <see cref="Branch"/> son geliştirme işinin dalı;
/// <see cref="LastEventAt"/> projenin son olayının zamanı; <see cref="LastActivity"/> mesaj dışındaki son olay (yoksa null).
/// </summary>
public sealed record ProjectSummary(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch, DateTimeOffset? LastEventAt, LastActivity? LastActivity);

/// <summary>Proje ayrıntısı (<c>GET /api/projects/{id}</c>): özet + işler, eski → yeni.</summary>
public sealed record ProjectDetail(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch, DateTimeOffset? LastEventAt, LastActivity? LastActivity, IReadOnlyList<Job> Jobs)
{
    /// <param name="newestFirst">Projenin işleri, yeni → eski (<see cref="IJobStore.ListAsync"/> sırası).</param>
    /// <param name="features">Projenin yol haritası (<see cref="IJobStore.ListFeaturesAsync"/>); evre buna da bakar.</param>
    public static ProjectDetail Of(Project project, IReadOnlyList<Job> newestFirst, IReadOnlyList<Feature> features, DateTimeOffset? lastEventAt,
        LastActivity? lastActivity)
    {
        var latest = newestFirst.Count > 0 ? newestFirst[0] : null;
        return new ProjectDetail(project.Id, project.Name, project.Idea, project.CreatedAt, project.ArchivedAt,
            latest is null ? null : ProjectPhases.Of(newestFirst, features),
            latest?.Stage,
            latest is { Status: JobStatus.WaitingGate } ? StageProfiles.Of(latest.Stage).Gate : null,
            JobWorker.LatestDevelopBranch(newestFirst),
            lastEventAt,
            lastActivity,
            [.. newestFirst.Reverse()]);
    }

    public ProjectSummary ToSummary() => new(Id, Name, Idea, CreatedAt, ArchivedAt, Phase, Stage, Gate, Branch, LastEventAt, LastActivity);
}

public static class ApiMessages
{
    public const int MaxInputLength = 8000;
    public const int MaxNameLength = 80;
    public const int MaxOverrideReasonLength = 500;
    public const string ActiveLimitReached = "En çok 2 aktif proje olabilir.";
    public const string ActiveLimitRule = "activeProjects";
    public const string OverrideReasonTooLong = "Gerekçe en çok 500 karakter olabilir.";
    public const string WrongPairingCode = "Kod yanlış ya da süresi dolmuş.";
    public const string EmptyBody = "İstek gövdesi boş olamaz.";
    public const string InvalidProject = "Proje kimliği geçersiz.";
    public const string EmptyName = "Proje adı boş olamaz.";
    public const string NameTooLong = "Proje adı en çok 80 karakter olabilir.";
    public const string EmptyInput = "Fikir metni boş olamaz.";
    public const string InputTooLong = "Fikir metni en çok 8000 karakter olabilir.";
    public const string ProjectExists = "Bu kimlikle bir proje zaten var.";
    public const string ProjectExistsRule = "projectIdTaken";
    public const string FolderExists = ProjectScaffolder.FolderExistsMessage;
    public const string ScaffoldFailed = "Proje klasörü kurulamadı";
    public const string ProjectNotFound = "Proje bulunamadı.";
    public const string ProjectBusy = "Projenin süren işi var; önce iptal et.";
    public const string JobNotFound = "İş bulunamadı.";
    public const string MissingDecision = "Karar (approve) belirtilmeli.";
    public const string EmptyRejectionNote = "Ret gerekçesi boş olamaz.";
    public const string EmptyRevisionNote = "Düzeltme notu boş olamaz.";
    public const string InvalidDecision = "Karar geçersiz.";
    public const string RevisionNotAllowed = "Bu kapıda düzeltme istenemez.";
    public const string NotWaitingDecision = "Bu iş karar beklemiyor.";
    public const string NotCancellable = "Bu iş iptal edilemez.";
    public const string NotRetryable = "Bu iş yeniden denenemez.";
    public const string DirtyTree = "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et.";
    public const string JobCreationRemoved = "İş doğrudan açılamaz; proje oluşturun (POST /api/projects).";
}
