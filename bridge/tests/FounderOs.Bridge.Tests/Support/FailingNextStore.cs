using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// <see cref="Failing"/> açıkken <see cref="IJobStore.CreateNextAsync"/> asıl depoya ulaşmadan atar ve düşen çağrı sayılır;
/// geri kalanı asıl depoya iletir.
/// </summary>
public sealed class FailingNextStore(IJobStore inner) : IJobStore
{
    private volatile bool _failing;
    private int _failedCalls;

    public bool Failing
    {
        get => _failing;
        set => _failing = value;
    }

    /// <summary>Düşürülen <see cref="IJobStore.CreateNextAsync"/> çağrılarının sayısı.</summary>
    public int FailedCalls => Volatile.Read(ref _failedCalls);

    public Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct) =>
        inner.CreateAsync(projectId, stage, input, ct);

    public Task<Job?> GetAsync(Guid id, CancellationToken ct) => inner.GetAsync(id, ct);

    public Task<IReadOnlyList<Job>> ListAsync(string? projectId, CancellationToken ct) => inner.ListAsync(projectId, ct);

    public Task<BridgeEvent?> TryMoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch,
        string agent, EventType type, string text, CancellationToken ct) =>
        inner.TryMoveAsync(id, from, to, patch, agent, type, text, ct);

    public Task<BridgeEvent> AppendEventAsync(Guid id, string agent, EventType type, string text, CancellationToken ct) =>
        inner.AppendEventAsync(id, agent, type, text, ct);

    public Task<IReadOnlyList<BridgeEvent>> ReadEventsAsync(Guid id, long afterSeq, CancellationToken ct) =>
        inner.ReadEventsAsync(id, afterSeq, ct);

    public Task<IReadOnlyList<Job>> ListByStatusAsync(JobStatus status, CancellationToken ct) =>
        inner.ListByStatusAsync(status, ct);

    public Task<int> CountMovedToAsync(JobStatus status, DateTimeOffset since, DateTimeOffset until, CancellationToken ct) =>
        inner.CountMovedToAsync(status, since, until, ct);

    public Task<Project?> GetProjectAsync(string id, CancellationToken ct) => inner.GetProjectAsync(id, ct);

    public Task<IReadOnlyList<Project>> ListProjectsAsync(CancellationToken ct) => inner.ListProjectsAsync(ct);

    public Task<IReadOnlyList<Project>> ListArchivedProjectsAsync(CancellationToken ct) => inner.ListArchivedProjectsAsync(ct);

    public Task<bool> ArchiveProjectAsync(string id, CancellationToken ct) => inner.ArchiveProjectAsync(id, ct);

    public Task<(Project Project, Job FirstJob)?> CreateProjectAsync(string id, string name, string idea, CancellationToken ct,
        string? overrideReason = null, string? sourceIdeaId = null) =>
        inner.CreateProjectAsync(id, name, idea, ct, overrideReason, sourceIdeaId);

    public Task<DateTimeOffset?> LastEventAtAsync(string projectId, CancellationToken ct) => inner.LastEventAtAsync(projectId, ct);

    public Task<LastActivity?> LastActivityAsync(string projectId, CancellationToken ct) => inner.LastActivityAsync(projectId, ct);

    public Task<Job?> CreateNextAsync(Guid after, NextJob next, CancellationToken ct)
    {
        if (_failing)
        {
            Interlocked.Increment(ref _failedCalls);
            throw new InvalidOperationException("sahte depo hatası");
        }
        return inner.CreateNextAsync(after, next, ct);
    }

    public Task<IReadOnlyList<Feature>> ListFeaturesAsync(string projectId, CancellationToken ct) => inner.ListFeaturesAsync(projectId, ct);

    public Task ReplaceRoadmapAsync(string projectId, IReadOnlyList<(string Title, string Summary)> items, CancellationToken ct) =>
        inner.ReplaceRoadmapAsync(projectId, items, ct);

    public Task<Feature> AddFeatureAsync(string projectId, FeatureKind kind, string title, string summary, int? refSeq, CancellationToken ct) =>
        inner.AddFeatureAsync(projectId, kind, title, summary, refSeq, ct);

    public Task<bool> DropFeatureAsync(string projectId, int seq, CancellationToken ct) => inner.DropFeatureAsync(projectId, seq, ct);

    public Task<IReadOnlyList<BridgeEvent>> ReadProjectEventsAsync(string projectId, long afterGlobalId, CancellationToken ct) =>
        inner.ReadProjectEventsAsync(projectId, afterGlobalId, ct);
}
