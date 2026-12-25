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
        // Sıradaki madde okunurken çıkarılırsa depo iş açmaz; zincir takılmasın diye sıradaki maddeyle yeniden denenir.
        for (var attempt = 0; attempt < MaxAdvanceAttempts; attempt++)
        {
            var (job, droppedMeanwhile) = await TryAdvanceAsync(projectId, ct);
            if (!droppedMeanwhile)
            {
                return job;
            }
        }
        return null;
    }

    private const int MaxAdvanceAttempts = 5;

    private async Task<(Job? Job, bool DroppedMeanwhile)> TryAdvanceAsync(string projectId, CancellationToken ct)
    {
        var jobs = await store.ListAsync(projectId, ct);
        if (jobs.Count == 0)
        {
            return (null, false);
        }
        var features = await store.ListFeaturesAsync(projectId, ct);
        if (Pipeline.Next(jobs, features) is not { } step)
        {
            return (null, false);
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
            return (job, false);
        }
        var dropped = step.FeatureSeq is { } seq2
            && (await store.ListFeaturesAsync(projectId, ct)).Any(f => f.Seq == seq2 && f.DroppedAt is not null);
        return (null, dropped);
    }

    /// <summary>Doğrulama kurtarmasında kurucu not yazmadıysa geliştiriciye giden not.</summary>
    public const string DefaultVerifyRecoveryNote = "Doğrulama iki kez düştü; doğrulama raporundaki hataları düzelt.";

    /// <summary>
    /// Yeniden deneme geliştiriciye düzeltme turu açar mı: iş <c>Failed</c>, aşama <c>Verify</c>, maddesi var ve
    /// <c>Quality.Fixable == true</c>. İptal edilmiş, maddesiz eski ve düzeltilemez doğrulama işleri aynı aşamayı yeniden koşar.
    /// </summary>
    public static bool RecoversToDevelop(Job failed) =>
        failed is { Status: JobStatus.Failed, Stage: Stage.Verify, FeatureSeq: not null, Quality.Fixable: true };

    /// <summary>
    /// Notlu yeniden deneme geliştiriciye kurucu düzeltmesi açar mı: iş <c>Failed</c>, aşama <c>Develop</c>, maddesi ve kayıtlı dalı var.
    /// Dalın depoda olup olmadığına bakmaz; onu çağıran denetler (<see cref="JobWorker.HasBranchAsync"/>).
    /// </summary>
    public static bool AcceptsDeveloperNote(Job failed) =>
        failed is { Status: JobStatus.Failed, Stage: Stage.Develop, FeatureSeq: not null } && !string.IsNullOrWhiteSpace(failed.Branch);

    /// <summary>
    /// Başarısız ya da iptal edilmiş işin yeniden denemesi: aynı aşama; <c>FeatureSeq</c>, <c>Reason</c>, <c>Note</c>, <c>Model</c> taşınır
    /// (tur sayacı sıfırlanmaz). Maddenin ilk geliştirmesi yeni işin kimliğiyle yeni dal açar; diğer işler aynı dalda sürer. Maddesiz eski
    /// geliştirme işinin dalı boş kalır (dal adı yeni işin kimliğinden türer, K4).
    /// <para>İstisna (<see cref="RecoversToDevelop"/>): düzeltilebilir sorunla düşen doğrulama aynı kodla yinelenmez; maddenin dalında
    /// <c>Develop</c>/<c>UserFix</c> işi açılır, not <paramref name="note"/> (kırpılmış) ya da <see cref="DefaultVerifyRecoveryNote"/>.
    /// UserFix doğrulama düzeltmesi penceresini yeniden açar (<see cref="FixBudget.CanVerifyFix"/>).</para>
    /// <para>İkinci istisna (<see cref="AcceptsDeveloperNote"/>): düşen maddeli geliştirme işi boş olmayan <paramref name="note"/> ile
    /// yeniden denenirse düşen işin dalında <c>Develop</c>/<c>UserFix</c> açılır, not kırpılmış <paramref name="note"/>'tur; model
    /// taşınmaz. Notsuz denemede ve öteki işlerde yukarıdaki kural geçerlidir, not yok sayılır.</para>
    /// </summary>
    public static NextJob RetryOf(Job failed, string? note = null)
    {
        var id = Guid.NewGuid();
        if (RecoversToDevelop(failed))
        {
            var userNote = string.IsNullOrWhiteSpace(note) ? DefaultVerifyRecoveryNote : note.Trim();
            // Dal yeni açılmaz: işçi UserFix'i maddenin mevcut dalına geçirir (bkz. JobWorker, düzeltme turu).
            return new NextJob(Stage.Develop, failed.Input, failed.FeatureSeq, JobReason.UserFix, userNote, failed.Branch, null, id);
        }
        if (!string.IsNullOrWhiteSpace(note) && AcceptsDeveloperNote(failed))
        {
            return new NextJob(Stage.Develop, failed.Input, failed.FeatureSeq, JobReason.UserFix, note.Trim(), failed.Branch, null, id);
        }
        var branch = failed.Stage == Stage.Develop && failed.Reason == JobReason.Initial
            ? failed.FeatureSeq is { } seq ? FeatureBranch(seq, id) : null
            : failed.Branch;
        return new NextJob(failed.Stage, failed.Input, failed.FeatureSeq, failed.Reason, failed.Note, branch, failed.Model, id);
    }

    /// <summary>Maddenin ilk geliştirme dalı, ör. <c>ozellik/03-1a2b3c4d</c>.</summary>
    public static string FeatureBranch(int seq, Guid developId) => $"{JobWorker.BranchPrefix}{seq:00}-{developId.ToString("N")[..8]}";
}
