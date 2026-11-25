using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

public sealed record JobPatch(string? SessionId = null, string? Result = null, string? Error = null, string? DecisionNote = null);

public interface IJobStore
{
    /// <summary>İşi <see cref="JobStatus.Queued"/> yazar; aynı transaction'da "Sıraya alındı" olayını ekler.</summary>
    Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct);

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
