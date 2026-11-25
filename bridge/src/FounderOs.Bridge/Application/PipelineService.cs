using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

/// <summary>Aşama zincirini ilerletir: projenin iş geçmişine ve yol haritasına <see cref="Pipeline.Next"/> uygulanır.</summary>
public sealed class PipelineService(IJobStore store, JobQueue queue, BridgeOptions options)
{
    /// <summary>
    /// <see cref="Pipeline.Next"/> bir adım veriyorsa ve henüz oluşmamışsa işi oluşturup kuyruğa koyar.
    /// Yinelenebilir: kaç kez (eşzamanlı da) çağrılırsa çağrılsın en çok bir iş oluşur; tekliği
    /// <see cref="IJobStore.CreateNextAsync"/> tek yazma transaction'ında sağlar. Oluşan işi döner, yoksa null.
    /// Dal: maddenin ilk geliştirmesi <c>ozellik/&lt;no iki hane&gt;-&lt;yeni işin ilk 8 hanesi&gt;</c>; diğer develop, verify, review
    /// ve merge işleri maddenin (madde yoksa projenin) son geliştirme işinin dalını alır. Model yalnız yükseltmede dolar.
    /// </summary>
    public async Task<Job?> AdvanceAsync(string projectId, CancellationToken ct)
    {
        var jobs = await store.ListAsync(projectId, ct);
        if (jobs.Count == 0)
        {
            return null;
        }
        var features = await store.ListFeaturesAsync(projectId, ct);
        if (Pipeline.Next(jobs, features) is not { } step)
        {
            return null;
        }
        var latest = jobs[0];
        var input = (await store.GetProjectAsync(projectId, ct))?.Idea ?? latest.Input;
        var id = Guid.NewGuid();
        var branch = step.Stage switch
        {
            Stage.Develop when step.Reason == JobReason.Initial && step.FeatureSeq is { } seq => FeatureBranch(seq, id),
            Stage.Develop or Stage.Verify or Stage.Review or Stage.Merge =>
                JobWorker.LatestDevelopBranch(step.FeatureSeq is null ? jobs : jobs.Where(j => j.FeatureSeq == step.FeatureSeq)),
            _ => null,
        };
        var next = new NextJob(step.Stage, input, step.FeatureSeq, step.Reason, step.Note, branch,
            step.Escalate ? options.EscalationModel : null, id);
        var job = await store.CreateNextAsync(latest.Id, next, ct);
        if (job is not null)
        {
            queue.Enqueue(job.Id);
        }
        return job;
    }

    /// <summary>Maddenin ilk geliştirme dalı, ör. <c>ozellik/03-1a2b3c4d</c>.</summary>
    public static string FeatureBranch(int seq, Guid developId) => $"{JobWorker.BranchPrefix}{seq:00}-{developId.ToString("N")[..8]}";
}
