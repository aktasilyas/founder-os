using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Api;

public sealed record CreateProjectRequest(string? Id, string? Name, string? Idea, string? OverrideReason = null,
    string? SourceIdeaId = null);

public sealed record PairRequest(string? Code);

public sealed record PairResponse(string Token);

public sealed record ActiveProject(string Id, string Name);

/// <summary>Aktif proje sınırı aşıldı (<c>409</c>); <see cref="Active"/> sınırı dolduran projeler.</summary>
public sealed record ActiveLimitResponse(string Error, string Rule, IReadOnlyList<ActiveProject> Active);

public sealed record IdeaHasProjectResponse(string Error, string Rule, string ProjectId);

/// <summary>Kapı kararı. <see cref="Action"/> (<c>approve</c> | <c>revise</c> | <c>reject</c>) varsa o geçerli; yoksa eski istemcinin <see cref="Approve"/> bool'u.</summary>
public sealed record DecisionRequest(bool? Approve, string? Note, string? Action = null);

public sealed record ErrorResponse(string Error);

/// <summary><c>POST /api/jobs/{id}/retry</c> isteğe bağlı gövdesi. Not yalnız doğrulama
/// kurtarmasında ve maddeli, dalı duran düşmüş geliştirmede geliştiriciye gider; öteki işlerde yok sayılır.</summary>
public sealed record RetryRequest(string? Note);

/// <summary>Yeni yol haritası isteği. <see cref="RefSeq"/> varsa birleşmiş bir maddenin düzeltmesidir.</summary>
public sealed record RequestBody(string? Text, int? RefSeq = null, string? OverrideReason = null);

/// <summary>Kural kodlu hata: <see cref="Rule"/> istemcinin makine okunur ayrımı.</summary>
public sealed record RuleErrorResponse(string Error, string Rule);

/// <summary>Yol haritasının şu anki durumu: çıkarılanlar <see cref="Total"/>'a girmez; <see cref="Current"/> koşan madde (yoksa null).</summary>
public sealed record Roadmap(int Total, int Merged, RoadmapCurrent? Current)
{
    public static Roadmap Of(IReadOnlyList<Feature> features, IReadOnlyList<Job> jobs)
    {
        var live = features.Where(f => f.DroppedAt is null).ToList();
        var current = live.FirstOrDefault(f => Features.StateOf(f, jobs) == FeatureState.Active);
        return new Roadmap(live.Count, live.Count(f => Features.StateOf(f, jobs) == FeatureState.Merged),
            current is null ? null : new RoadmapCurrent(current.Seq, current.Title, current.Kind));
    }
}

public sealed record RoadmapCurrent(int Seq, string Title, FeatureKind Kind);

/// <summary>Yol haritası maddesinin API görünümü; <see cref="State"/> işlerinden türetilir.</summary>
public sealed record FeatureView(int Seq, FeatureKind Kind, string Title, string Summary, int? RefSeq, FeatureState State)
{
    public static FeatureView Of(Feature f, IReadOnlyList<Job> jobs) => new(f.Seq, f.Kind, f.Title, f.Summary, f.RefSeq, Features.StateOf(f, jobs));
}

/// <summary><see cref="RunUsage"/> alanlarının toplamı (model yok).</summary>
public sealed record UsageTotals(long InputTokens, long OutputTokens, long CacheReadTokens, long CacheWriteTokens, decimal CostUsd,
    long DurationMs, int Turns)
{
    public static readonly UsageTotals Zero = new(0, 0, 0, 0, 0m, 0, 0);

    public UsageTotals Add(RunUsage u) => new(InputTokens + u.InputTokens, OutputTokens + u.OutputTokens, CacheReadTokens + u.CacheReadTokens,
        CacheWriteTokens + u.CacheWriteTokens, CostUsd + u.CostUsd, DurationMs + u.DurationMs, Turns + u.Turns);
}

/// <summary>Projenin ölçülen kullanımı: toplam ve ajan başına (ajan = işin aşamasının ajanı). Kullanımı olmayan iş toplamı bozmaz.</summary>
public sealed record UsageReport(UsageTotals Total, IReadOnlyDictionary<string, UsageTotals> ByAgent)
{
    public static UsageReport Of(IEnumerable<Job> jobs)
    {
        var total = UsageTotals.Zero;
        var byAgent = new SortedDictionary<string, UsageTotals>(StringComparer.Ordinal);
        foreach (var job in jobs)
        {
            if (job.Usage is not { } usage)
            {
                continue;
            }
            var agent = StageProfiles.Of(job.Stage).Agent;
            total = total.Add(usage);
            byAgent[agent] = byAgent.GetValueOrDefault(agent, UsageTotals.Zero).Add(usage);
        }
        return new UsageReport(total, byAgent);
    }
}

/// <summary>
/// Proje özeti (<c>GET /api/projects</c>). Durum saklanmaz, son işten türetilir: <see cref="Phase"/> ve <see cref="Stage"/>
/// son işin; <see cref="Gate"/> karar bekleniyorsa kapının adı; <see cref="Branch"/> son geliştirme işinin dalı;
/// <see cref="LastEventAt"/> projenin son olayının zamanı; <see cref="LastActivity"/> mesaj dışındaki son olay (yoksa null);
/// <see cref="Roadmap"/> yol haritasının özeti (K5; maddesiz projede 0/0/null).
/// </summary>
public sealed record ProjectSummary(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch, DateTimeOffset? LastEventAt, LastActivity? LastActivity, Roadmap Roadmap,
    string? SourceIdeaId);

/// <summary>Proje ayrıntısı (<c>GET /api/projects/{id}</c>): özet + işler (eski → yeni), maddeler (Seq artan) ve kullanım.</summary>
public sealed record ProjectDetail(string Id, string Name, string Idea, DateTimeOffset CreatedAt, DateTimeOffset? ArchivedAt,
    ProjectPhase? Phase, Stage? Stage, string? Gate, string? Branch, DateTimeOffset? LastEventAt, LastActivity? LastActivity, IReadOnlyList<Job> Jobs,
    Roadmap Roadmap, IReadOnlyList<FeatureView> Features, UsageReport Usage, string? SourceIdeaId)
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
            [.. newestFirst.Reverse()],
            Roadmap.Of(features, newestFirst),
            [.. features.OrderBy(f => f.Seq).Select(f => FeatureView.Of(f, newestFirst))],
            UsageReport.Of(newestFirst),
            project.SourceIdeaId);
    }

    public ProjectSummary ToSummary() => new(Id, Name, Idea, CreatedAt, ArchivedAt, Phase, Stage, Gate, Branch, LastEventAt, LastActivity, Roadmap, SourceIdeaId);
}

/// <summary>Yeni hedef isteği (<c>POST /api/goals</c>). <see cref="Horizon"/>: <c>day</c> | <c>week</c> | <c>month</c> | <c>quarter</c>.</summary>
public sealed record CreateGoalRequest(string? Title, string? Horizon);

/// <summary>
/// Hedefin API görünümü (F1-1 sözleşmesi): <see cref="Id"/> Guid metni, <see cref="Horizon"/> küçük harfli ufuk adı,
/// zamanlar Unix milisaniye (UTC); <see cref="ArchivedAt"/> arşivlenmemişse <c>null</c>.
/// </summary>
public sealed record GoalView(string Id, string Title, string Horizon, long CreatedAt, long? ArchivedAt)
{
    public static GoalView Of(Goal g) => new(g.Id.ToString("D"), g.Title, Goals.ToWire(g.Horizon), g.CreatedAt.ToUnixTimeMilliseconds(),
        g.ArchivedAt?.ToUnixTimeMilliseconds());
}

/// <summary><c>GET /api/goals</c> yanıtı.</summary>
public sealed record GoalList(IReadOnlyList<GoalView> Goals);

/// <summary><c>GET /api/digest</c> içindeki ufka göre etkin hedef sayıları.</summary>
public sealed record DigestGoals(int Day, int Week, int Month, int Quarter);

/// <summary><c>GET /api/digest</c> yanıtı. Zamanlar Unix ms (UTC).</summary>
public sealed record DigestView(long Since, long Until, int Done, int WaitingGate, int Failed, int ActiveProjects, DigestGoals Goals,
    IReadOnlyList<string> Lines)
{
    public static DigestView Of(Digest d) => new(d.Since.ToUnixTimeMilliseconds(), d.Until.ToUnixTimeMilliseconds(), d.Counts.Done,
        d.Counts.WaitingGate, d.Counts.Failed, d.Counts.ActiveProjects,
        new DigestGoals(d.Counts.GoalsDay, d.Counts.GoalsWeek, d.Counts.GoalsMonth, d.Counts.GoalsQuarter), d.Lines);
}

public static class ApiMessages
{
    public const int MaxRequestBodyBytes = 256 * 1024;
    public const string RequestBodyTooLarge = "İstek gövdesi çok büyük.";
    public const int MaxInputLength = 8000;
    public const int MaxNameLength = 80;
    public const int MaxOverrideReasonLength = 500;
    public const string ActiveLimitReached = "En çok 2 aktif proje olabilir.";
    public const string ActiveLimitRule = "activeProjects";
    public const string OverrideReasonTooLong = "Gerekçe en çok 500 karakter olabilir.";
    public const string WrongPairingCode = "Kod yanlış ya da süresi dolmuş.";
    public const string LocalDecisionRejected = "Karar bu bilgisayardan verilemez; telefondan ver.";
    public const string EmptyBody = "İstek gövdesi boş olamaz.";
    public const string InvalidProject = "Proje kimliği geçersiz.";
    public const string InvalidSourceIdea = "Fikir kimliği geçersiz.";
    public const string IdeaHasProject = "Bu fikirden açılmış bir proje var.";
    public const string IdeaHasProjectRule = "ideaHasProject";
    public const string EmptyName = "Proje adı boş olamaz.";
    public const string NameTooLong = "Proje adı en çok 80 karakter olabilir.";
    public const string EmptyInput = "Fikir metni boş olamaz.";
    public const string InputTooLong = "Fikir metni en çok 8000 karakter olabilir.";
    public const string ProjectExists = "Bu kimlikle bir proje zaten var.";
    public const string ProjectExistsRule = "projectIdTaken";
    public const string FolderExists = ProjectScaffolder.FolderExistsMessage;
    public const string ScaffoldFailed = "Proje klasörü kurulamadı";
    public const string RecordFailed = "Proje kaydı yazılamadı.";

    /// <summary>Kurulum ya da kayıt yarıda kalınca: köprü klasörü silmez; yalnız klasör adı yazılır, tam yol değil.</summary>
    public static string FolderLeftIncomplete(string folderName) =>
        $"Proje klasörü yarım kaldı ve yerinde bırakıldı: {folderName}. Aynı kimlikle yeniden denemeden önce klasörü kendin kaldır.";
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
    public const int MaxRetryNoteLength = 2000;
    public const string RetryNoteTooLong = "Not en çok 2000 karakter olabilir.";
    public const string InvalidRetryBody = "İstek gövdesi geçersiz.";
    public const string MissingRepo = "Proje klasörü bulunamadı ya da git deposu değil; bilgisayardan bakılmalı.";
    public const string DirtyTree = "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et.";
    public const int MaxRequestLength = 500;
    public const int MaxTitleLength = 40;
    public const string EmptyRequest = "İstek metni boş olamaz.";
    public const string RequestTooLong = "İstek metni en çok 500 karakter olabilir.";
    public const string FixNeedsMerged = "Düzeltme yalnız birleşmiş bir iş için istenebilir.";
    public const string RoadmapNotApproved = "Yol haritası henüz onaylanmadı.";
    public const string ProjectStopped = "Bu proje durduruldu.";
    public const string FeatureStarted = "Başlamış iş yol haritasından çıkarılamaz.";
    public const string FeatureNotFound = "Yol haritasında böyle bir iş yok.";
    public const string JobCreationRemoved = "İş doğrudan açılamaz; proje oluşturun (POST /api/projects).";
    public const string EmptyGoalTitle = "Hedef başlığı boş olamaz.";
    public const string GoalTitleTooLong = "Hedef başlığı en çok 120 karakter olabilir.";
    public const string InvalidGoalHorizon = "Hedef ufku geçersiz; day, week, month ya da quarter olmalı.";
    public const string GoalLimitReached = "Bu ufukta en çok 3 etkin hedef olabilir; önce birini arşivle.";
    public const string GoalNotFound = "Hedef bulunamadı.";
}
