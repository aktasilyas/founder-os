using System.Text;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Domain.Docs;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Kuyruktan sırayla iş alır ve işin aşamasını koşar; aynı anda tek koşu. Git işlemlerini (dal, commit, fark,
/// birleştirme) köprü yapar. Her <see cref="JobStatus.Done"/> geçişinden sonra ve açılışta zincir ilerletilir.
/// </summary>
public sealed class JobWorker(
    IJobStore store,
    EventHub hub,
    JobQueue queue,
    IAgentRunner runner,
    IGitClient git,
    PipelineService pipeline,
    Verifier verifier,
    ModelPolicy models,
    BridgeOptions options,
    ILogger<JobWorker> logger) : BackgroundService
{
    public const string BridgeAgent = "kopru";
    public const string RestartedMessage = "Köprü yeniden başladı, koşu yarıda kaldı.";
    public const string InvalidProjectMessage = "Proje kimliği geçersiz.";
    public const string MissingRepoMessage = "Proje klasörü bulunamadı ya da git deposu değil.";
    public const string DirtyTreeMessage = "Proje klasöründe commit edilmemiş değişiklik var; aşama başlatılmadı.";
    public const string LeftoverFilesMessage =
        "Önceki işin dalından kalan üretilmiş dosyalar ana dalda commit edilmemiş görünüyor; aşama başlatılmadı, önceki dala dönüldü. " +
        "Dosyalar bilgisayardan kaldırılıp yeniden denenmeli.";
    public const string MissingBranchMessage = "Geliştirme dalı bulunamadı.";
    public const string MergedMessage = "Ana dala birleştirildi.";
    public const string StageDirective = PromptBuilder.StageDirective;
    public const string SpecFormatMessage = "Görev tanımı beklenen biçimde değil. Belgede içi dolu bir \"## Kabul ölçütleri\" bölümü bulunmalı.";
    public const string MissingFeatureMessage = "Yol haritasında bu iş bulunamadı.";

    public const string MainBranch = "main";
    public const string BranchPrefix = "ozellik/";
    public const string FeatureCommitMessage = "feat: ilk özellik";
    public const string PatchCommitMessage = "docs: degisiklik";
    public const string WipCommitMessage = "wip: yarım kalan geliştirme";
    public const string MergeCommitMessage = "merge: ilk özellik";
    public const string VerifyCommitMessage = "chore: dogrulama";
    public const string VerifyFailedPrefix = "Doğrulama başarısız: ";
    private const int MaxVerifyTail = 1500;
    public const string PatchFile = "cikti/degisiklik.patch";
    public const string ArchitectureFile = "cikti/mimari.md";
    public const string RoadmapFile = "cikti/yol-haritasi.md";
    public const string DecisionLogFile = "cikti/kararlar.md";
    public const string PlanCommitMessage = "docs: plan";
    public const string ReviewFormatMessage = "İnceleme beklenen biçimde değil: hüküm satırı yok.";
    public const string QualityPassedMessage = "Kalite eşiği geçti.";
    public const string QualityFixMessage = "Kalite eşiği geçilemedi; düzeltme turu açılıyor.";

    /// <summary>Köprünün belgeleri; maddesi olan işin farkına ve dosya alanı denetimine girmez.</summary>
    public const string OutputDir = "cikti";
    public const string PubspecFile = "pubspec.yaml";

    // Maddenin klasöründeki (Features.Folder) dosyalar.
    public const string DevelopNotesFile = "gelistirme.md";
    public const string FeaturePatchFile = "degisiklik.patch";
    public const string VerifyReportFile = "dogrulama.md";
    public const string ReviewFile = "inceleme.md";

    /// <summary>Araştırma aşamasının araçları (<see cref="StageProfiles"/>'tan).</summary>
    public static readonly IReadOnlyList<string> ResearchTools = StageProfiles.Of(Stage.Research).Tools;

    private const int MaxStderr = 500;
    private const int MaxEventText = 2000;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);
    private static readonly CancellationToken None = CancellationToken.None;

    /// <summary>
    /// Doluysa bir koşudan yaşayan süreç kalmış olabilir (<see cref="ProcessContainmentException.MayStillRun"/>): köprü kapanana dek
    /// hiçbir iş koşmaz ve işçi git adımı atmaz. Yalnız işçi döngüsü okur ve yazar.
    /// </summary>
    private string? _mayStillRun;

    /// <summary>İstisna süreç kalmış olabileceğini söylüyorsa bunu köprünün ömrü boyunca hatırlar.</summary>
    private bool NoteMayStillRun(Exception ex)
    {
        if (ex is not ProcessContainmentException { MayStillRun: true })
        {
            return false;
        }
        logger.LogError(ex, "Koşudan süreç kalmış olabilir; köprü yeniden başlatılana dek iş koşulmayacak.");
        _mayStillRun ??= ex.Message;
        return true;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await RecoverAsync(stoppingToken);
        while (!stoppingToken.IsCancellationRequested)
        {
            Guid id;
            try
            {
                id = await queue.DequeueAsync(stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }

            try
            {
                await ProcessAsync(id, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                // Kapanış: iş Running kalır, açılışta kurtarılır.
                break;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "İş işlenemedi: {JobId}", id);
            }
        }
    }

    private async Task RecoverAsync(CancellationToken ct)
    {
        foreach (var job in await store.ListByStatusAsync(JobStatus.Running, ct))
        {
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.Failed, new JobPatch(Error: RestartedMessage), EventType.Error, RestartedMessage);
            if (job.Stage is Stage.Develop or Stage.Verify)
            {
                await SaveInterruptedAsync(job);
            }
        }
        foreach (var job in await store.ListByStatusAsync(JobStatus.Queued, ct))
        {
            queue.Enqueue(job.Id);
        }
        // Son işi Done/Approved kalmış (sıradaki iş oluşmadan durmuş) projeler; diğerlerinde AdvanceAsync bir şey yapmaz.
        foreach (var project in await store.ListProjectsAsync(ct))
        {
            await AdvanceAsync(project.Id);
        }
    }

    /// <summary>
    /// Köprü geliştirme ya da doğrulama koşusunun ortasında öldüyse yarım iş geliştirme dalında saklanır ve dalda kalınır.
    /// </summary>
    private async Task SaveInterruptedAsync(Job job)
    {
        var workDir = ResolveWorkDir(options.ProjectsRoot, job.ProjectId);
        if (_mayStillRun is not null || workDir is null || !IsRepository(workDir))
        {
            return;
        }
        try
        {
            var branch = job.Stage == Stage.Develop ? BranchName(job) : await BranchOfAsync(job);
            if (branch is not null && await git.CurrentBranchAsync(workDir, None) == branch)
            {
                if (job.Stage == Stage.Develop)
                {
                    await SaveWipAsync(workDir, branch);
                }
                else
                {
                    // Doğrulama dalda kalır (bkz. VerifyAsync); yalnız komutların bıraktığı değişiklikler commit edilir.
                    await git.CommitAllAsync(workDir, VerifyCommitMessage, None);
                }
            }
        }
        catch (Exception ex) when (IsSaveRefusal(ex))
        {
            NoteMayStillRun(ex);
            logger.LogWarning(ex, "İş {JobId}: yarım geliştirme saklanamadı.", job.Id);
        }
    }

    /// <summary>
    /// Yarım işi saklarken beklenen retler: git hatası, korumalı yol kapısı, köprü dışında doldurulmuş index, süreç kapsaması.
    /// Hiçbiri commit atmaz ve index'e dokunmaz; başka istisna tipi yakalanmaz.
    /// </summary>
    private static bool IsSaveRefusal(Exception ex) =>
        ex is GitException or ProtectedPathStagedException or IndexNotOwnedException or ProcessContainmentException;

    private async Task ProcessAsync(Guid id, CancellationToken stoppingToken)
    {
        var job = await store.GetAsync(id, stoppingToken);
        if (job is null || job.Status != JobStatus.Queued)
        {
            return;
        }

        var runToken = queue.BeginRun(id, stoppingToken);
        try
        {
            if (await MoveAsync(id, JobStatus.Queued, JobStatus.Running, new JobPatch(), EventType.Status, StartText(job.Stage)) is null)
            {
                return;
            }

            if (_mayStillRun is { } blocked)
            {
                await FailAsync(id, null, blocked);
                return;
            }

            var workDir = ResolveWorkDir(options.ProjectsRoot, job.ProjectId);
            if (workDir is null)
            {
                await FailAsync(id, null, InvalidProjectMessage);
                return;
            }
            // Klasörü proje oluşturma açar (şablon + git init); işçi açmaz.
            if (!IsRepository(workDir))
            {
                await FailAsync(id, null, MissingRepoMessage);
                return;
            }

            await RunStageAsync(job, workDir, runToken, stoppingToken);
        }
        finally
        {
            queue.EndRun(id);
        }
    }

    private async Task RunStageAsync(Job job, string workDir, CancellationToken runToken, CancellationToken stoppingToken)
    {
        var profile = StageProfiles.Of(job.Stage);
        string? branch = null; // Geliştirmede: açılmış dal; hata/iptalde yarım iş buraya saklanır.
        string? sessionId = null;
        RunUsage? usage = null;
        try
        {
            await git.EnsureLocalExcludesAsync(workDir, None);
            if (!await git.IsCleanAsync(workDir, None))
            {
                await FailAsync(job.Id, null, DirtyTreeMessage);
                return;
            }

            // Maddesi olan iş: maddesi yol haritasında olmalı. Maddesiz eski (K4) işler K4 yolunu izler.
            Feature? feature = null;
            if (job.FeatureSeq is not null && (feature = await FeatureOfAsync(job)) is null)
            {
                await FailAsync(job.Id, null, MissingFeatureMessage);
                return;
            }

            switch (job.Stage)
            {
                case Stage.Research or Stage.Scope or Stage.Plan or Stage.Spec:
                    var previous = await git.CurrentBranchAsync(workDir, None);
                    if (previous != MainBranch)
                    {
                        await git.CheckoutAsync(workDir, MainBranch, None);
                        // Atlanan dalda eklenen .gitignore'un yok saydığı dosyalar `main`'de izlenmeyen kalır ve görev tanımının
                        // commit'ine girerdi. Dosya silinmez: önceki dala dönülür, ağaç orada yine temizdir.
                        if (job.Stage == Stage.Spec && !await git.IsCleanAsync(workDir, None))
                        {
                            await git.CheckoutAsync(workDir, previous, None);
                            await FailAsync(job.Id, null, LeftoverFilesMessage);
                            return;
                        }
                    }
                    break;
                case Stage.Develop when feature is not null && job.Reason != JobReason.Initial:
                    // Düzeltme turu: maddenin dalında sürer, yeni dal açılmaz.
                    branch = BranchName(job);
                    await git.CheckoutAsync(workDir, branch, None);
                    break;
                case Stage.Develop:
                    await git.CreateBranchAsync(workDir, BranchName(job), None);
                    branch = BranchName(job);
                    break;
                case Stage.Review:
                    if (await BranchOfAsync(job) is not { } reviewed)
                    {
                        await FailAsync(job.Id, null, MissingBranchMessage);
                        return;
                    }
                    await git.CheckoutAsync(workDir, reviewed, None);
                    break;
                case Stage.Verify:
                    await VerifyAsync(job, feature, profile, workDir, runToken, stoppingToken);
                    return;
                case Stage.Merge:
                    await MergeAsync(job, feature, workDir, runToken);
                    return;
            }

            var outcome = await RunAgentAsync(job, profile, workDir, runToken, stoppingToken);
            sessionId = outcome.SessionId;
            usage = outcome.Usage;
            if (outcome.Cancelled)
            {
                if (branch is not null)
                {
                    await TrySaveWipAsync(job, workDir, branch);
                }
                if (_mayStillRun is { } left)
                {
                    await FailAsync(job.Id, sessionId, left, usage);
                    return;
                }
                await MoveAsync(job.Id, JobStatus.Running, JobStatus.Cancelled, new JobPatch(SessionId: sessionId, Usage: usage), EventType.Status, "Koşu iptal edildi.");
                return;
            }
            if (outcome.Error is { } error)
            {
                if (branch is not null && await TrySaveWipAsync(job, workDir, branch) is { } gitError)
                {
                    error += "\n" + gitError;
                }
                await FailAsync(job.Id, sessionId, error, usage);
                return;
            }

            await CompleteAsync(job, feature, profile, workDir, outcome.SessionId, outcome.Result!, usage);
        }
        catch (Exception ex) when (NoteMayStillRun(ex))
        {
            await FailAsync(job.Id, sessionId, ex.Message, usage);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            var message = ex is GitException ? GitFailure(ex.Message) : $"İş işlenemedi: {ex.Message}";
            if (ex is not GitException)
            {
                logger.LogError(ex, "İş {JobId} işlenirken hata.", job.Id);
            }
            if (branch is not null && await TrySaveWipAsync(job, workDir, branch) is { } gitError)
            {
                message += "\n" + gitError;
            }
            await FailAsync(job.Id, sessionId, message, usage);
        }
    }

    /// <summary>Koşu başarılı: çıktıyı yazar, aşamanın commit'lerini atar, kapıya ya da Done'a taşır.</summary>
    private async Task CompleteAsync(Job job, Feature? feature, StageProfile profile, string workDir, string? sessionId, string result, RunUsage? usage)
    {
        var patch = new JobPatch(SessionId: sessionId, Result: result, Usage: usage);
        switch (job.Stage)
        {
            case Stage.Develop:
                var branch = BranchName(job);
                // Önce yalnız ajanın değişiklikleri; çıktı dosyaları ayrı commit'te.
                if (!await git.CommitAllAsync(workDir, DevelopCommitMessage(job, feature), None))
                {
                    // Dalda kalınır (bkz. SaveWipAsync): `main`'e dönmek, dalda eklenen .gitignore'un yok saydığı dosyaları
                    // `main`'de izlenmeyen bırakır ve retry'ı kirli ağaçla engellerdi.
                    await FailAsync(job.Id, sessionId, FailureMessages.NoChanges, usage);
                    return;
                }
                if (feature is null)
                {
                    var diff = await git.DiffAsync(workDir, MainBranch, branch, null, None);
                    await WriteOutputAsync(workDir, profile.OutputFile!, result);
                    await WriteOutputAsync(workDir, PatchFile, diff);
                }
                else
                {
                    // Fark `cikti/`'yı içermez: önceki turun yaması ve belgeler sonraki turun farkına karışmaz.
                    var diff = await git.DiffAsync(workDir, MainBranch, branch, OutputDir, None);
                    var folder = Features.Folder(feature);
                    await WriteOutputAsync(workDir, $"{folder}/{DevelopNotesFile}", result);
                    await WriteOutputAsync(workDir, $"{folder}/{FeaturePatchFile}", diff);
                }
                await git.CommitAllAsync(workDir, PatchCommitMessage, None);
                break;
            case Stage.Plan:
                // Ajan dosya yazmaz: son iletisi bölünür; bozuksa yol haritası yazılmaz, iş anlaşılır bir hatayla düşer.
                var (plan, planError) = PlanDocuments.Parse(result);
                if (plan is null)
                {
                    await FailAsync(job.Id, sessionId, planError!, usage);
                    return;
                }
                await WriteOutputAsync(workDir, ArchitectureFile, plan.Architecture + "\n");
                await WriteOutputAsync(workDir, RoadmapFile, plan.Roadmap + "\n");
                // Yol haritası henüz yazılmadı ve plan maddeleri hep Feature olduğu için günlüğün İstekler bölümü boştur.
                await WriteDecisionLogAsync(job with { Result = result }, workDir, []);
                await git.CommitAllAsync(workDir, PlanCommitMessage, None);
                // Yol haritası yalnız belgeler commit'lendikten sonra yazılır: düşen plan işi yol haritası bırakmaz.
                await store.ReplaceRoadmapAsync(job.ProjectId, plan.Items, None);
                break;
            case Stage.Spec:
                // Belge tek, çit dışı başlıktan başlar; öncesindeki giriş atılır, işin sonucu bütün ileti olarak kalır (TaskDocument).
                if (TaskDocument.Extract(result) is not { } task)
                {
                    await FailAsync(job.Id, sessionId, SpecFormatMessage, usage);
                    return;
                }
                if (feature is null)
                {
                    await FailAsync(job.Id, sessionId, MissingFeatureMessage, usage);
                    return;
                }
                await WriteOutputAsync(workDir, $"{Features.Folder(feature)}/{profile.OutputFile}", task);
                await WriteDecisionLogAsync(job with { Result = result }, workDir);
                await git.CommitAllAsync(workDir, $"docs: gorev {feature.Seq:00}", None);
                break;
            case Stage.Review when feature is not null:
                await CompleteReviewAsync(job, feature, workDir, patch);
                return;
            default:
                await WriteOutputAsync(workDir, profile.OutputFile!, result);
                await git.CommitAllAsync(workDir, OutputCommitMessage(job.Stage), None);
                break;
        }

        if (profile.Gate is { } gate)
        {
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, patch, EventType.Gate, gate);
            return;
        }
        if (await MoveAsync(job.Id, JobStatus.Running, JobStatus.Done, patch, EventType.Status, DoneText(job.Stage)) is not null)
        {
            await AdvanceAsync(job.ProjectId);
        }
    }

    /// <summary>
    /// Maddesi olan inceleme: hüküm satırı yoksa iş düşer. Varsa <c>inceleme.md</c> commit'lenir, eşik (<see cref="QualityGate"/>) köprünün
    /// ölçtükleriyle değerlendirilir ve <see cref="FixBudget.Decide"/> kapıya mı (<c>birlestirme</c>) yoksa Done'a mı gidileceğini söyler;
    /// Done'dan sonra <see cref="Pipeline"/> birleştirmeyi ya da düzeltme turunu açar. İki durumda da sonuç işe yazılır.
    /// </summary>
    private async Task CompleteReviewAsync(Job job, Feature feature, string workDir, JobPatch patch)
    {
        var review = patch.Result!;
        if (ReviewDocuments.Mergeable(review) is null)
        {
            await FailAsync(job.Id, patch.SessionId, ReviewFormatMessage, patch.Usage);
            return;
        }
        var folder = Features.Folder(feature);
        // İnceleme koşusu bu dala geçmişti (RunStageAsync); boş olamaz.
        var branch = await BranchOfAsync(job) ?? BranchName(job);
        await WriteOutputAsync(workDir, $"{folder}/{ReviewFile}", review);
        await git.CommitAllAsync(workDir, OutputCommitMessage(Stage.Review), None);

        var featureJobs = (await store.ListAsync(job.ProjectId, None)).Where(j => j.FeatureSeq == feature.Seq).ToList();
        var lastVerify = featureJobs.FirstOrDefault(j => j.Stage == Stage.Verify);
        // Test azalma kapısı (F0-5): değişen test dosyalarının taban (ortak ata) ve dal (dalın ucu) sayıları yalnız git nesnelerinden
        // okunur. Yol listesi okunamazsa liste boş sayılmaz; bir tarafın okuma hatası o yolu "ölçülemedi" yapar. İkisi de kapıyı geçirmez.
        var testFiles = new List<TestFileCount>();
        var testFilesUnreadable = false;
        try
        {
            var mergeBase = await git.MergeBaseAsync(workDir, MainBranch, branch, None);
            foreach (var change in (await git.ChangedPathsAsync(workDir, MainBranch, branch, None)).Where(c => TestCount.IsTestFile(c.Path)))
            {
                async Task<FileRead> ReadSide(string revision)
                {
                    try
                    {
                        return await git.ReadFileAsync(workDir, revision, change.Path, None);
                    }
                    catch (GitException)
                    {
                        return FileRead.Unreadable;
                    }
                }
                testFiles.Add(TestFileCount.Measure(change.Path, change.Status, await ReadSide(mergeBase), await ReadSide(branch)));
            }
        }
        catch (GitException)
        {
            testFilesUnreadable = true;
        }
        var input = new QualityInput(
            VerifyRan: lastVerify is { Status: JobStatus.Done, Result: { } report } && !report.Contains(Verifier.NotDefinedMessage, StringComparison.Ordinal),
            Review: review,
            // Görev tanımı ve mimari `main`'de (dalın ayrıldığı commit) okunur: `cikti/` farka girmediği için geliştiricinin dalda
            // yaptığı değişiklik (alanı ya da onaylı paketleri genişletmek) kendi eşiğini gevşetemez.
            Task: await git.ReadAtMergeBaseAsync(workDir, MainBranch, branch, $"{folder}/{StageProfiles.Of(Stage.Spec).OutputFile}", None) ?? "",
            Architecture: await git.ReadAtMergeBaseAsync(workDir, MainBranch, branch, ArchitectureFile, None) ?? "",
            ChangedFiles: await git.ChangedFilesAsync(workDir, MainBranch, branch, OutputDir, None),
            Pubspec: ReadOutput(workDir, PubspecFile),
            BasePubspec: await git.ReadAtMergeBaseAsync(workDir, MainBranch, branch, PubspecFile, None),
            TestFiles: testFiles,
            TestFilesUnreadable: testFilesUnreadable);
        var verdict = QualityGate.Evaluate(input);
        // O an koşan inceleme henüz Done değil; sayılmaz.
        var outcome = FixBudget.Decide(verdict, FixBudget.FailedReviews(featureJobs));
        patch = patch with { Quality = verdict };
        if (outcome == ReviewOutcome.Gate)
        {
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, patch, EventType.Gate, StageProfiles.Of(Stage.Review).Gate!);
            return;
        }
        var text = outcome == ReviewOutcome.AutoMerge ? QualityPassedMessage : QualityFixMessage;
        if (await MoveAsync(job.Id, JobStatus.Running, JobStatus.Done, patch, EventType.Status, text) is not null)
        {
            await AdvanceAsync(job.ProjectId);
        }
    }

    /// <summary>
    /// Birleştirme: ajan yok. `main`'e geçer, işin dalını (eski işte projenin son geliştirme dalını) `--no-ff` birleştirir.
    /// Yalnız proje deposunun `main` dalına yapılır.
    /// </summary>
    private async Task MergeAsync(Job job, Feature? feature, string workDir, CancellationToken runToken)
    {
        if (await BranchOfAsync(job) is not { } branch)
        {
            await FailAsync(job.Id, null, MissingBranchMessage);
            return;
        }
        if (runToken.IsCancellationRequested)
        {
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.Cancelled, new JobPatch(), EventType.Status, "Koşu iptal edildi.");
            return;
        }
        await git.CheckoutAsync(workDir, MainBranch, None);
        await git.MergeNoFfAsync(workDir, branch, feature is null ? MergeCommitMessage : $"merge: {feature.Title}", None);
        var text = feature is null ? MergedMessage : $"{feature.Title} ana dala birleştirildi.";
        if (await MoveAsync(job.Id, JobStatus.Running, JobStatus.Done, new JobPatch(), EventType.Status, text) is not null)
        {
            await AdvanceAsync(job.ProjectId);
        }
    }

    /// <summary>
    /// Doğrulama: ajan yok. Geliştirme dalında sabit komutları koşar, her komut bittikçe bir olay yazar, raporu dalda commit eder
    /// (komutların değiştirdiği izlenen dosyalar da bu commit'e girer) ve dalda kalır. `main`'e dönülmez: geliştiricinin dalda
    /// eklediği `.gitignore` dosyalarının yok saydığı üretilmiş dosyalar (`flutter pub get` çıktıları) `main`'de izlenmeyen
    /// dosya olur ve sonraki aşamanın temizlik denetimini düşürür. Başarısız komutta ya da kapatılmış testte iş Failed olur; maddesi
    /// olan işte sonuç (düzeltilebilir) işe yazılır ve zincir ilerletilir: <see cref="Pipeline"/> düzeltme işini açar ya da açmaz.
    /// </summary>
    private async Task VerifyAsync(Job job, Feature? feature, StageProfile profile, string workDir, CancellationToken runToken,
        CancellationToken stoppingToken)
    {
        if (await BranchOfAsync(job) is not { } branch)
        {
            await FailAsync(job.Id, null, MissingBranchMessage);
            return;
        }
        await git.CheckoutAsync(workDir, branch, None);
        VerifyReport report;
        try
        {
            report = await verifier.RunAsync(workDir, runToken,
                step => PublishAsync(job.Id, EventType.Tool, $"{step.Command}: {Verifier.Describe(step)}"));
        }
        catch (OperationCanceledException) when (!stoppingToken.IsCancellationRequested)
        {
            await SaveVerifyAsync(workDir, null);
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.Cancelled, new JobPatch(), EventType.Status, "Koşu iptal edildi.");
            return;
        }

        if (!report.Ran)
        {
            await PublishAsync(job.Id, EventType.Message, Verifier.NotDefinedMessage);
        }
        var markdown = report.ToMarkdown();
        var reportPath = feature is null ? profile.OutputFile! : $"{Features.Folder(feature)}/{VerifyReportFile}";
        await SaveVerifyAsync(workDir, (reportPath, markdown));

        if (report.Ran && !report.Passed)
        {
            var failed = report.Steps[^1];
            string error;
            if (failed.ExitCode == 0 && failed.Skipped > 0)
            {
                error = $"{VerifyFailedPrefix}kapatılmış test var ({failed.Skipped})";
            }
            else
            {
                var tail = failed.Tail.Length > MaxVerifyTail ? failed.Tail[^MaxVerifyTail..] : failed.Tail;
                error = VerifyFailedPrefix + failed.Command + "\n" + tail;
            }
            if (feature is null)
            {
                await FailAsync(job.Id, null, error);
                return;
            }
            var quality = new QualityVerdict(false, [error.Split('\n')[0]], true);
            if (await FailAsync(job.Id, null, error, quality: quality) is not null)
            {
                await AdvanceAsync(job.ProjectId);
            }
            return;
        }
        if (await MoveAsync(job.Id, JobStatus.Running, JobStatus.Done, new JobPatch(Result: markdown), EventType.Status,
                report.Ran ? "Doğrulama geçti." : "Doğrulama atlandı.") is not null)
        {
            await AdvanceAsync(job.ProjectId);
        }
    }

    /// <summary>Raporu (varsa) yazar ve daldaki bütün değişiklikleri commit eder; dal değişmez.</summary>
    private async Task SaveVerifyAsync(string workDir, (string Path, string Text)? output)
    {
        if (output is { } o)
        {
            await WriteOutputAsync(workDir, o.Path, o.Text);
        }
        await git.CommitAllAsync(workDir, VerifyCommitMessage, None);
    }

    private async Task PublishAsync(Guid jobId, EventType type, string text) =>
        hub.Publish(await store.AppendEventAsync(jobId, BridgeAgent, type, text, None));

    private sealed record AgentOutcome(bool Cancelled, string? SessionId, string? Result, string? Error, RunUsage? Usage = null);

    private async Task<AgentOutcome> RunAgentAsync(Job job, StageProfile profile, string workDir,
        CancellationToken runToken, CancellationToken stoppingToken)
    {
        var parser = new StreamJsonParser(profile.Agent);
        string? sessionId = null;
        ParsedLine? final = null;
        RunUsage? usage = null;
        int exitCode = -1;
        string? failure = null;
        var (prompt, lessons) = await PromptAsync(job);
        foreach (var lesson in lessons)
        {
            // Telefon yeniden eskiye sıralar: ders üstte, kaynağı altında görünür.
            await PublishAsync(job.Id, EventType.Status, CompanyMemory.OriginLine(lesson.Origins));
            await PublishAsync(job.Id, EventType.Status, $"Ders: {lesson.Text}");
        }
        var systemFile = WriteSystemPrompt(options, job.Id, profile.RoleFile!);
        try
        {
            var spec = new AgentRunSpec(workDir, prompt, profile.Tools, profile.AllowedTools,
                profile.DisallowedTools, systemFile, profile.Timeout, job.Model ?? models.For(profile.Agent));
            exitCode = await runner.RunAsync(spec, async line =>
            {
                foreach (var parsed in parser.Parse(line))
                {
                    sessionId ??= parsed.SessionId;
                    if (parsed.IsFinal)
                    {
                        final = parsed;
                        usage = parsed.Usage;
                    }
                    hub.Publish(await store.AppendEventAsync(job.Id, parsed.Agent, parsed.Type, parsed.Text, None));
                }
            }, runToken);
        }
        catch (TimeoutException)
        {
            failure = $"Koşu {profile.Timeout.TotalMinutes:0} dakikayı aştı ve durduruldu.";
        }
        catch (OperationCanceledException) when (!stoppingToken.IsCancellationRequested)
        {
            return new AgentOutcome(true, sessionId, null, null, usage);
        }
        catch (Exception ex) when (NoteMayStillRun(ex))
        {
            return new AgentOutcome(false, sessionId, null, ex.Message, usage);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            logger.LogError(ex, "Koşu başlatılamadı: {JobId}", job.Id);
            failure = $"Koşu başlatılamadı: {ex.Message}";
        }
        finally
        {
            TryDelete(systemFile);
            if (parser.SkippedLines > 0)
            {
                logger.LogWarning("İş {JobId}: {Count} çıktı satırı ayrıştırılamadı ve atlandı.", job.Id, parser.SkippedLines);
            }
        }

        if (failure is null && exitCode == 0 && final is { IsError: false })
        {
            return new AgentOutcome(false, sessionId, final.FullResult ?? final.Text, null, usage);
        }

        failure ??= final switch
        {
            { IsError: true } => $"Ajan hata bildirdi: {final.FullResult ?? final.Text}",
            null => $"Koşu sonuç vermeden bitti (çıkış kodu {exitCode}).",
            _ => $"Koşu hata koduyla bitti (çıkış kodu {exitCode}).",
        };
        var stderr = runner.LastStderr?.Trim();
        if (!string.IsNullOrEmpty(stderr))
        {
            failure += "\n" + (stderr.Length > MaxStderr ? stderr[..MaxStderr] : stderr);
        }
        return new AgentOutcome(false, sessionId, null, failure, usage);
    }

    /// <summary>
    /// Yarım değişiklikleri dalda commit eder ve dalda kalır; git hatasında iletiyi döner. Koşudan süreç kalmış olabilirse git'e
    /// dokunmaz: yarım iş klasörde kalır.
    /// </summary>
    private async Task<string?> TrySaveWipAsync(Job job, string workDir, string branch)
    {
        if (_mayStillRun is not null)
        {
            return null;
        }
        try
        {
            await SaveWipAsync(workDir, branch);
            return null;
        }
        catch (Exception ex) when (IsSaveRefusal(ex))
        {
            NoteMayStillRun(ex);
            logger.LogWarning(ex, "İş {JobId}: yarım geliştirme saklanamadı.", job.Id);
            return GitFailure(ex.Message);
        }
    }

    private async Task SaveWipAsync(string workDir, string branch)
    {
        // Yalnız geliştirme dalındaysak commit edilir; başka dalda (ör. main) yarım iş commit'lenmez.
        // Dalda kalınır: `main`'e dönmek, dalda eklenen .gitignore yüzünden yok sayılan dosyaları `main`'de izlenmeyen bırakırdı
        // ve retry'ı kirli ağaçla engellerdi. Yeniden deneme yeni dalı zaten `main`'den açar (bkz. IGitClient.CreateBranchAsync).
        if (await git.CurrentBranchAsync(workDir, None) == branch)
        {
            await git.CommitAllAsync(workDir, WipCommitMessage, None);
        }
    }

    /// <summary>İşin istemi: proje, madde, düzeltilen madde, son birleşen işin incelemesi ve maddenin önceki incelemeleri; yanında isteme giren dersler.</summary>
    private async Task<(string Prompt, IReadOnlyList<Lesson> Lessons)> PromptAsync(Job job)
    {
        var project = await store.GetProjectAsync(job.ProjectId, None) ?? new Project(job.ProjectId, job.ProjectId, job.Input, job.CreatedAt);
        if (job.FeatureSeq is not { } seq)
        {
            return (PromptBuilder.Build(new PromptContext(project, job, null, null, null, [], false)), []);
        }
        var features = await store.ListFeaturesAsync(job.ProjectId, None);
        var jobs = await store.ListAsync(job.ProjectId, None);
        var feature = features.FirstOrDefault(f => f.Seq == seq);
        var fixedItem = feature?.RefSeq is { } refSeq ? features.FirstOrDefault(f => f.Seq == refSeq) : null;
        var lastMerge = jobs.FirstOrDefault(j => j.Stage == Stage.Merge && j.Status == JobStatus.Done && j.FeatureSeq is not null);
        var merged = lastMerge is null ? null : features.FirstOrDefault(f => f.Seq == lastMerge.FeatureSeq);
        var reviews = jobs.Where(j => j.FeatureSeq == seq && j.Stage == Stage.Review && j.Id != job.Id).ToList();
        var lessons = feature is not null && PromptBuilder.UsesLessons(job) ? await LessonsAsync(job, jobs) : [];
        var prompt = PromptBuilder.Build(new PromptContext(project, job, feature, fixedItem,
            merged is null ? null : $"{Features.Folder(merged)}/inceleme.md",
            reviews.FirstOrDefault()?.Quality?.Issues ?? [],
            reviews.Any(j => j.Result is not null), lessons.Select(lesson => lesson.Text).ToArray()));
        return (prompt, lessons);
    }

    private async Task<IReadOnlyList<Lesson>> LessonsAsync(Job job, IReadOnlyList<Job> currentProjectJobs)
    {
        try
        {
            var projects = await store.ListProjectsAsync(None);
            var archived = await store.ListArchivedProjectsAsync(None);
            var sources = new List<LessonSource>();
            foreach (var projectId in projects.Concat(archived).Select(project => project.Id).Distinct(StringComparer.Ordinal))
            {
                var jobs = projectId == job.ProjectId ? currentProjectJobs : await store.ListAsync(projectId, None);
                foreach (var source in jobs)
                {
                    if (source.Id == job.Id || !CountsForLessons(source)
                        || source.FeatureSeq is not { } seq || source.Quality is not { Issues.Count: > 0 } quality)
                    {
                        continue;
                    }
                    var issues = quality.Issues.Select(LessonCategories.Of).OfType<string>().Distinct(StringComparer.Ordinal).ToArray();
                    sources.Add(new LessonSource(source.ProjectId, seq, issues, source.UpdatedAt));
                }
            }
            return CompanyMemory.LessonsWithOrigins(sources);
        }
        catch (Exception ex)
        {
            // İstisna ayrıntıları depodaki ham içerik taşıyabilir.
            logger.LogWarning("İş {JobId}: geçmiş dersler okunamadı ({ErrorType}).", job.Id, ex.GetType().Name);
            return [];
        }
    }

    /// <summary>Biten ya da kurucunun karar verdiği inceleme ve düşen doğrulama; düşen inceleme ile iptal edilen iş sayılmaz.</summary>
    private static bool CountsForLessons(Job job) => (job.Stage, job.Status) is
        (Stage.Review, JobStatus.Done or JobStatus.Approved or JobStatus.Revised or JobStatus.Rejected)
        or (Stage.Verify, JobStatus.Failed);

    private async Task<Feature?> FeatureOfAsync(Job job) => job.FeatureSeq is { } seq
        ? (await store.ListFeaturesAsync(job.ProjectId, None)).FirstOrDefault(f => f.Seq == seq && f.DroppedAt is null)
        : null;

    /// <summary><c>cikti/kararlar.md</c>: projenin işleri (biten iş sonucuyla) ve yol haritası.</summary>
    private async Task WriteDecisionLogAsync(Job finished, string workDir, IReadOnlyList<Feature>? features = null)
    {
        var oldestFirst = (await store.ListAsync(finished.ProjectId, None)).Reverse().Select(j => j.Id == finished.Id ? finished : j).ToList();
        features ??= await store.ListFeaturesAsync(finished.ProjectId, None);
        await WriteOutputAsync(workDir, DecisionLogFile, DecisionLog.Render(oldestFirst, features, TimeZoneInfo.Local));
    }

    /// <summary>
    /// Doğrulama, inceleme ve birleştirmenin dalı: işin kendi dalı; boşsa (v3'ten kalan eski iş) maddenin, madde yoksa projenin son
    /// geliştirme işinin dalı.
    /// </summary>
    private async Task<string?> BranchOfAsync(Job job)
    {
        if (job.Branch is { } own)
        {
            return own;
        }
        var jobs = await store.ListAsync(job.ProjectId, None);
        return LatestDevelopBranch(job.FeatureSeq is null ? jobs : jobs.Where(j => j.FeatureSeq == job.FeatureSeq));
    }

    /// <summary>Geliştirme commit'i: eski işte K4 iletisi; maddenin ilk yazımında <c>feat: {ad}</c>, düzeltmede <c>fix: {ad}</c>.</summary>
    private static string DevelopCommitMessage(Job job, Feature? feature) => feature is null
        ? FeatureCommitMessage
        : job.Reason == JobReason.Initial ? $"feat: {feature.Title}" : $"fix: {feature.Title}";

    private static string? ReadOutput(string workDir, string relativePath)
    {
        var path = Path.Combine(workDir, relativePath.Replace('/', Path.DirectorySeparatorChar));
        return File.Exists(path) ? File.ReadAllText(path, Encoding.UTF8) : null;
    }

    /// <summary>Projenin son geliştirme işinin dalı; geliştirme işi yoksa null. <paramref name="newestFirst"/>: yeni → eski.</summary>
    public static string? LatestDevelopBranch(IEnumerable<Job> newestFirst) =>
        newestFirst.FirstOrDefault(j => j.Stage == Stage.Develop) is { } develop ? BranchName(develop) : null;

    private async Task AdvanceAsync(string projectId)
    {
        try
        {
            await pipeline.AdvanceAsync(projectId, None);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Proje {ProjectId}: zincir ilerletilemedi.", projectId);
        }
    }

    private static async Task WriteOutputAsync(string workDir, string relativePath, string text)
    {
        var path = Path.Combine(workDir, relativePath.Replace('/', Path.DirectorySeparatorChar));
        Directory.CreateDirectory(Path.GetDirectoryName(path)!);
        await File.WriteAllTextAsync(path, text, Utf8NoBom, None);
    }

    private Task<BridgeEvent?> FailAsync(Guid id, string? sessionId, string rawError, RunUsage? usage = null, QualityVerdict? quality = null)
    {
        var error = FailureMessages.Describe(rawError);
        return MoveAsync(id, JobStatus.Running, JobStatus.Failed,
            new JobPatch(SessionId: sessionId, Error: error, Usage: usage, Quality: quality), EventType.Error,
            error.Length > MaxEventText ? string.Concat(error.AsSpan(0, MaxEventText - 1), "…") : error);
    }

    private async Task<BridgeEvent?> MoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch, EventType type, string text)
    {
        // Durum yazmaları kapanışta da tamamlansın diye iptal edilmez.
        var e = await store.TryMoveAsync(id, from, to, patch, BridgeAgent, type, text, None);
        if (e is null)
        {
            logger.LogWarning("İş {JobId}: {From} → {To} geçişi çakıştı, atlandı.", id, from, to);
        }
        else
        {
            hub.Publish(e);
        }
        return e;
    }

    private static string GitFailure(string message) => $"Git işlemi başarısız: {message}";

    private static bool IsRepository(string workDir) => Directory.Exists(Path.Combine(workDir, ".git"));

    /// <summary>İşin dalı (<see cref="Job.Branch"/>); boşsa (eski iş) `ozellik/` + iş kimliğinin ilk 8 hanesi.</summary>
    public static string BranchName(Job develop) => develop.Branch ?? BranchPrefix + develop.Id.ToString("N")[..8];

    /// <summary>
    /// Dal depoda var ve `main` ile ortak atası okunabiliyor mu; salt okunur. Git hatası "yok" sayılır: ilk geliştirme dal açılmadan
    /// düştüyse dal yalnız kayıttadır.
    /// </summary>
    public static async Task<bool> HasBranchAsync(IGitClient git, string workDir, string branch, CancellationToken ct)
    {
        try
        {
            await git.MergeBaseAsync(workDir, MainBranch, branch, ct);
            return true;
        }
        catch (GitException)
        {
            return false;
        }
    }

    private static string StartText(Stage stage) => stage switch
    {
        Stage.Research => "Araştırma koşusu başladı.",
        Stage.Scope => "Kapsam koşusu başladı.",
        Stage.Plan => "Kuruluş koşusu başladı.",
        Stage.Spec => "Görev tanımı koşusu başladı.",
        Stage.Develop => "Geliştirme koşusu başladı.",
        Stage.Verify => "Doğrulama başladı.",
        Stage.Review => "İnceleme koşusu başladı.",
        _ => "Birleştirme başladı.",
    };

    private static string DoneText(Stage stage) => stage switch
    {
        Stage.Research => "Araştırma tamamlandı.",
        Stage.Spec => "Görev tanımı yazıldı.",
        Stage.Develop => "Geliştirme tamamlandı.",
        _ => "Aşama tamamlandı.",
    };

    private static string OutputCommitMessage(Stage stage) => stage switch
    {
        Stage.Research => "docs: arastirma",
        Stage.Scope => "docs: kapsam",
        _ => "docs: inceleme",
    };

    /// <summary>Proje klasörünün tam yolu; kimlik geçersizse ya da kök dışına çıkıyorsa null.</summary>
    public static string? ResolveWorkDir(string projectsRoot, string projectId)
    {
        if (!ProjectId.IsValid(projectId) || string.IsNullOrWhiteSpace(projectsRoot))
        {
            return null;
        }
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(projectsRoot)) + Path.DirectorySeparatorChar;
        var full = Path.GetFullPath(Path.Combine(root, projectId));
        return full.StartsWith(root, StringComparison.OrdinalIgnoreCase) ? full : null;
    }

    /// <summary>`degismez-kurallar.md` + boş satır + aşamanın rol dosyası → geçici klasörde BOM'suz UTF-8 dosya.</summary>
    public static string WriteSystemPrompt(BridgeOptions options, Guid jobId, string roleFile)
    {
        var rules = File.ReadAllText(Path.Combine(options.RolesDir, "degismez-kurallar.md"), Encoding.UTF8);
        var role = File.ReadAllText(Path.Combine(options.RolesDir, roleFile), Encoding.UTF8);
        Directory.CreateDirectory(options.TempDir);
        var path = Path.Combine(options.TempDir, $"{jobId}-system.md");
        File.WriteAllText(path, rules.TrimEnd() + "\n\n" + role, Utf8NoBom);
        return path;
    }

    private void TryDelete(string path)
    {
        try
        {
            File.Delete(path);
        }
        catch (IOException ex)
        {
            logger.LogWarning(ex, "Geçici dosya silinemedi: {Path}", path);
        }
    }
}
