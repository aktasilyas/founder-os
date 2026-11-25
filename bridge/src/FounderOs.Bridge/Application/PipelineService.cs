using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

/// <summary>Aşama zincirini ilerletir: projenin son işine <see cref="Pipeline.Next"/> uygulanır.</summary>
public sealed class PipelineService(IJobStore store, JobQueue queue)
{
    /// <summary>
    /// Projenin son işine bakar; <see cref="Pipeline.Next"/> bir aşama veriyorsa ve henüz oluşmamışsa oluşturup kuyruğa koyar.
    /// Yinelenebilir: kaç kez (eşzamanlı da) çağrılırsa çağrılsın en çok bir iş oluşur; tekliği
    /// <see cref="IJobStore.CreateNextAsync"/> tek yazma transaction'ında sağlar. Oluşan işi döner, yoksa null.
    /// </summary>
    public async Task<Job?> AdvanceAsync(string projectId, CancellationToken ct)
    {
        var latest = (await store.ListAsync(projectId, ct)).FirstOrDefault();
        if (latest is null || Pipeline.Next(latest.Stage, latest.Status) is not { } next)
        {
            return null;
        }
        var input = (await store.GetProjectAsync(projectId, ct))?.Idea ?? latest.Input;
        var job = await store.CreateNextAsync(latest.Id, new NextJob(next, input), ct);
        if (job is not null)
        {
            queue.Enqueue(job.Id);
        }
        return job;
    }
}
