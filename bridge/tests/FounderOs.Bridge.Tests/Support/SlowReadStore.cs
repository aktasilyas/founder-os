using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>ReadEventsAsync'i verilen görev bitene dek bekletir; geri kalanı asıl depoya iletir.</summary>
public sealed class SlowReadStore(IJobStore inner, Task gate) : IJobStore
{
    public Task<Job> CreateAsync(string projectId, Stage stage, string input, CancellationToken ct) =>
        inner.CreateAsync(projectId, stage, input, ct);

    public Task<Job?> GetAsync(Guid id, CancellationToken ct) => inner.GetAsync(id, ct);

    public Task<IReadOnlyList<Job>> ListAsync(string? projectId, CancellationToken ct) => inner.ListAsync(projectId, ct);

    public Task<BridgeEvent?> TryMoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch,
        string agent, EventType type, string text, CancellationToken ct) =>
        inner.TryMoveAsync(id, from, to, patch, agent, type, text, ct);

    public Task<BridgeEvent> AppendEventAsync(Guid id, string agent, EventType type, string text, CancellationToken ct) =>
        inner.AppendEventAsync(id, agent, type, text, ct);

    public async Task<IReadOnlyList<BridgeEvent>> ReadEventsAsync(Guid id, long afterSeq, CancellationToken ct)
    {
        var snapshot = await inner.ReadEventsAsync(id, afterSeq, ct);
        await gate.WaitAsync(ct);
        return snapshot;
    }

    public Task<IReadOnlyList<Job>> ListByStatusAsync(JobStatus status, CancellationToken ct) =>
        inner.ListByStatusAsync(status, ct);

    public Task<Project?> GetProjectAsync(string id, CancellationToken ct) => inner.GetProjectAsync(id, ct);

    public Task<IReadOnlyList<Project>> ListProjectsAsync(CancellationToken ct) => inner.ListProjectsAsync(ct);

    public Task<IReadOnlyList<Project>> ListArchivedProjectsAsync(CancellationToken ct) => inner.ListArchivedProjectsAsync(ct);

    public Task<bool> ArchiveProjectAsync(string id, CancellationToken ct) => inner.ArchiveProjectAsync(id, ct);

    public Task<(Project Project, Job FirstJob)?> CreateProjectAsync(string id, string name, string idea, CancellationToken ct,
        string? overrideReason = null) =>
        inner.CreateProjectAsync(id, name, idea, ct, overrideReason);

    public Task<DateTimeOffset?> LastEventAtAsync(string projectId, CancellationToken ct) => inner.LastEventAtAsync(projectId, ct);

    public Task<LastActivity?> LastActivityAsync(string projectId, CancellationToken ct) => inner.LastActivityAsync(projectId, ct);

    public Task<Job?> CreateNextAsync(Guid after, Stage stage, string input, CancellationToken ct) =>
        inner.CreateNextAsync(after, stage, input, ct);

    public async Task<IReadOnlyList<BridgeEvent>> ReadProjectEventsAsync(string projectId, long afterGlobalId, CancellationToken ct)
    {
        var snapshot = await inner.ReadProjectEventsAsync(projectId, afterGlobalId, ct);
        await gate.WaitAsync(ct);
        return snapshot;
    }
}
