using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

public sealed record JobPatch(string? SessionId = null, string? Result = null, string? Error = null, string? DecisionNote = null);

public interface IJobStore
{
    /// <summary>
    /// İşi <see cref="JobStatus.Queued"/> yazar; aynı transaction'da "Sıraya alındı" olayını ekler.
    /// Proje kaydı yoksa açar (ad = kimlik, fikir = girdi), varsa dokunmaz. K1'in <c>POST /api/jobs</c> yolu kalktı (Görev 5);
    /// API bunu çağırmaz, işler <see cref="CreateProjectAsync"/> ve <see cref="CreateNextAsync"/> ile doğar. Depo ve olay testleri kullanır.
    /// </summary>
    Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct);

    Task<Project?> GetProjectAsync(string id, CancellationToken ct);

    /// <summary>Arşivlenmemiş projeler, yeni → eski.</summary>
    Task<IReadOnlyList<Project>> ListProjectsAsync(CancellationToken ct);

    /// <summary>Arşivlenmiş projeler, yeni → eski.</summary>
    Task<IReadOnlyList<Project>> ListArchivedProjectsAsync(CancellationToken ct);

    /// <summary>
    /// Projeyi arşivler (yalnız <c>archived_at</c> yazılır; işler, olaylar ve klasör kalır). Zaten arşivliyse true, zamanı değişmez.
    /// Proje yoksa ya da koşan veya sıradaki işi varsa false döner ve hiçbir şey yazmaz; denetim ve yazma tek ifadededir.
    /// </summary>
    Task<bool> ArchiveProjectAsync(string id, CancellationToken ct);

    /// <summary>
    /// Projeyi ve ilk (research) işini tek transaction'da yazar; kimlik varsa null.
    /// <paramref name="overrideReason"/> doluysa aynı transaction'da ilk işe <c>kullanici</c> ajanıyla "Sınır aşıldı: …" status olayı yazılır.
    /// </summary>
    Task<(Project Project, Job FirstJob)?> CreateProjectAsync(string id, string name, string idea, CancellationToken ct,
        string? overrideReason = null);

    /// <summary>Projenin son olayının zamanı; olayı yoksa null.</summary>
    Task<DateTimeOffset?> LastEventAtAsync(string projectId, CancellationToken ct);

    /// <summary>Projenin <see cref="EventType.Message"/> dışındaki son olayı; yoksa null.</summary>
    Task<LastActivity?> LastActivityAsync(string projectId, CancellationToken ct);

    /// <summary>
    /// Sonraki işi yalnız <paramref name="after"/> projenin son işiyse, ardından iş yoksa ve proje arşivli değilse oluşturur; aksi hâlde null.
    /// Denetim ve yazma aynı yazma transaction'ındadır.
    /// </summary>
    Task<Job?> CreateNextAsync(Guid after, Stage stage, string input, CancellationToken ct);

    /// <summary>Projenin bütün işlerinin olayları, <see cref="BridgeEvent.GlobalId"/> sırasıyla.</summary>
    Task<IReadOnlyList<BridgeEvent>> ReadProjectEventsAsync(string projectId, long afterGlobalId, CancellationToken ct);

    Task<Job?> GetAsync(Guid id, CancellationToken ct);

    /// <summary>Yeni → eski.</summary>
    Task<IReadOnlyList<Job>> ListAsync(string? projectId, CancellationToken ct);

    /// <summary>
    /// Durumu ve olayı tek transaction'da yazar. İş <paramref name="from"/> durumunda değilse null döner, hiçbir şey yazmaz.
    /// İzinsiz geçişte <see cref="InvalidOperationException"/> fırlatır.
    /// </summary>
    Task<BridgeEvent?> TryMoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch,
        string agent, EventType type, string text, CancellationToken ct);

    Task<BridgeEvent> AppendEventAsync(Guid id, string agent, EventType type, string text, CancellationToken ct);

    Task<IReadOnlyList<BridgeEvent>> ReadEventsAsync(Guid id, long afterSeq, CancellationToken ct);

    /// <summary>Eski → yeni (oluşturulma sırası).</summary>
    Task<IReadOnlyList<Job>> ListByStatusAsync(JobStatus status, CancellationToken ct);
}
