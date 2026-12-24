using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.AspNetCore.Http.Json;
using Microsoft.Extensions.Options;

namespace FounderOs.Bridge.Api;

public static class ProjectEndpoints
{
    // Proje oluşturma tek tek yapılır: kimlik denetimi, klasör kurulumu ve kayıt arasına ikinci bir istek giremez.
    private static readonly SemaphoreSlim CreateLock = new(1, 1);

    public static void MapProjectEndpoints(this IEndpointRouteBuilder app)
    {
        var projects = app.MapGroup("/api/projects");
        projects.MapPost("", CreateAsync);
        projects.MapGet("", ListAsync);
        projects.MapGet("{id}", GetAsync);
        projects.MapDelete("{id}", ArchiveAsync);
        projects.MapGet("{id}/events", StreamAsync);
        projects.MapPost("{id}/requests", RequestAsync);
        projects.MapDelete("{id}/features/{seq:int}", DropFeatureAsync);
    }

    private static IResult Error(int status, string message) => Results.Json(new ErrorResponse(message), statusCode: status);

    private static IResult IdTaken() =>
        Results.Json(new RuleErrorResponse(ApiMessages.ProjectExists, ApiMessages.ProjectExistsRule), statusCode: StatusCodes.Status409Conflict);

    private static IResult NotFound() => Error(StatusCodes.Status404NotFound, ApiMessages.ProjectNotFound);

    /// <summary>
    /// Sıra: doğrulama → kimlik var mı (409) → fikir bağı var mı (409) → aktif proje sınırı
    /// → klasör şablondan kurulur (doluysa 409, kurulamazsa 500, kayıt yazılmaz)
    /// → proje ve ilk iş tek transaction'da yazılır → iş kuyruğa girer. Böylece işçi klasörsüz iş görmez, klasörsüz proje kaydı kalmaz.
    /// Köprü klasör silmez: kurulum ya da kayıt yarıda kalırsa klasör yerinde bırakılır, hata klasörün adını söyler
    /// (aynı kimlikle yeniden deneme, klasör dolu olduğu için 409 alır; klasörü kurucu kaldırır).
    /// Aktif proje sınırı dolmuşsa ve geçerli <c>overrideReason</c> yoksa 409 (klasör açılmaz);
    /// gerekçe varsa proje açılır ve ilk işe <c>kullanici</c> ajanıyla "Sınır aşıldı: …" olayı yazılır.
    /// </summary>
    private static async Task<IResult> CreateAsync(CreateProjectRequest? body, IJobStore store, JobQueue queue,
        ProjectScaffolder scaffolder, BridgeOptions options, ILoggerFactory loggers, CancellationToken ct)
    {
        if (body is null)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyBody);
        }
        if (!ProjectId.IsValid(body.Id) || JobWorker.ResolveWorkDir(options.ProjectsRoot, body.Id!) is not { } workDir)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.InvalidProject);
        }
        var name = body.Name?.Trim();
        if (string.IsNullOrEmpty(name))
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyName);
        }
        if (name.Length > ApiMessages.MaxNameLength)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.NameTooLong);
        }
        if (string.IsNullOrWhiteSpace(body.Idea))
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyInput);
        }
        if (body.Idea.Length > ApiMessages.MaxInputLength)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.InputTooLong);
        }
        var overrideReason = body.OverrideReason?.Trim();
        if (overrideReason is { Length: > ApiMessages.MaxOverrideReasonLength })
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.OverrideReasonTooLong);
        }
        var sourceIdeaId = body.SourceIdeaId;
        if (sourceIdeaId is not null
            && (sourceIdeaId.Length is < 1 or > 64 || !sourceIdeaId.All(c => char.IsAsciiLetterOrDigit(c) || c is '-' or '_')))
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.InvalidSourceIdea);
        }
        var id = body.Id!;
        var idea = body.Idea;

        await CreateLock.WaitAsync(ct);
        try
        {
            if (await store.GetProjectAsync(id, ct) is not null)
            {
                return IdTaken();
            }
            var projects = await store.ListProjectsAsync(ct);
            if (sourceIdeaId is not null
                && projects.FirstOrDefault(p => string.Equals(p.SourceIdeaId, sourceIdeaId, StringComparison.Ordinal)) is { } existing)
            {
                return Results.Json(new IdeaHasProjectResponse(ApiMessages.IdeaHasProject, ApiMessages.IdeaHasProjectRule, existing.Id),
                    statusCode: StatusCodes.Status409Conflict);
            }
            string? recordedOverride = null;
            if (await ActiveProjectsAsync(store, projects, ct) is { Count: >= ProjectLimits.MaxActiveProjects } active)
            {
                if (string.IsNullOrEmpty(overrideReason))
                {
                    return Results.Json(new ActiveLimitResponse(ApiMessages.ActiveLimitReached, ApiMessages.ActiveLimitRule, active),
                        statusCode: StatusCodes.Status409Conflict);
                }
                recordedOverride = overrideReason;
            }
            var logger = loggers.CreateLogger(typeof(ProjectEndpoints));
            var folderName = Path.GetFileName(workDir);
            try
            {
                await scaffolder.CreateAsync(workDir, name, idea, ct);
            }
            catch (InvalidOperationException ex) when (ex.Message == ProjectScaffolder.FolderExistsMessage)
            {
                return Error(StatusCodes.Status409Conflict, ApiMessages.FolderExists);
            }
            catch (ScaffoldIncompleteException ex)
            {
                logger.LogWarning(ex.InnerException, "Proje {ProjectId}: kurulum yarıda kaldı, klasör {Folder} yerinde bırakıldı.", id, ex.FolderName);
                return Error(StatusCodes.Status500InternalServerError,
                    $"{ApiMessages.ScaffoldFailed}: {ex.Message.TrimEnd('.')}. {ApiMessages.FolderLeftIncomplete(ex.FolderName)}");
            }
            catch (OperationCanceledException)
            {
                logger.LogWarning("Proje {ProjectId}: istek kurulum sırasında kesildi; klasör {Folder} yarım kalmış olabilir.", id, folderName);
                throw;
            }
            catch (Exception ex) when (ex is GitException or IOException or UnauthorizedAccessException or InvalidOperationException)
            {
                return Error(StatusCodes.Status500InternalServerError, $"{ApiMessages.ScaffoldFailed}: {ex.Message}");
            }

            // Klasör kuruldu: kayıt istemci bağlantıyı kapatsa da yazılır. Yazılamazsa klasör silinmez.
            (Project Project, Job FirstJob)? created;
            try
            {
                created = await store.CreateProjectAsync(id, name, idea, CancellationToken.None, recordedOverride, sourceIdeaId);
            }
            catch (Exception ex)
            {
                logger.LogWarning(ex, "Proje {ProjectId}: kayıt yazılamadı, klasör {Folder} yerinde bırakıldı.", id, folderName);
                return Error(StatusCodes.Status500InternalServerError,
                    $"{ApiMessages.RecordFailed} {ApiMessages.FolderLeftIncomplete(folderName)}");
            }
            if (created is not { } pair)
            {
                logger.LogWarning("Proje {ProjectId}: kimlik alınmış, klasör {Folder} yerinde bırakıldı.", id, folderName);
                return Results.Json(new RuleErrorResponse($"{ApiMessages.ProjectExists} {ApiMessages.FolderLeftIncomplete(folderName)}",
                    ApiMessages.ProjectExistsRule), statusCode: StatusCodes.Status409Conflict);
            }
            queue.Enqueue(pair.FirstJob.Id);
            return Results.Created($"/api/projects/{id}", ProjectDetail.Of(pair.Project, [pair.FirstJob], [], await store.LastEventAtAsync(id, CancellationToken.None),
                await store.LastActivityAsync(id, CancellationToken.None)));
        }
        finally
        {
            CreateLock.Release();
        }
    }

    /// <summary>Aktif projeler (arşivsiz; evresi çalışıyor, karar bekliyor ya da başarısız), yeni → eski.</summary>
    private static async Task<IReadOnlyList<ActiveProject>> ActiveProjectsAsync(IJobStore store, IReadOnlyList<Project> projects, CancellationToken ct)
    {
        var active = new List<ActiveProject>();
        foreach (var project in projects)
        {
            var jobs = await store.ListAsync(project.Id, ct);
            if (jobs.Count > 0 && ProjectLimits.IsActive(ProjectPhases.Of(jobs, await store.ListFeaturesAsync(project.Id, ct))))
            {
                active.Add(new ActiveProject(project.Id, project.Name));
            }
        }
        return active;
    }

    /// <summary>
    /// Projeyi arşivler: listeden kalkar, kimliği yeniden kullanılamaz; işler, olaylar ve proje klasörü olduğu gibi kalır.
    /// Zaten arşivliyse yine 204. Koşan ya da sıradaki işi varsa 409.
    /// </summary>
    private static async Task<IResult> ArchiveAsync(string id, IJobStore store, CancellationToken ct)
    {
        if (await store.GetProjectAsync(id, ct) is null)
        {
            return NotFound();
        }
        return await store.ArchiveProjectAsync(id, ct)
            ? Results.NoContent()
            : Error(StatusCodes.Status409Conflict, ApiMessages.ProjectBusy);
    }

    /// <summary>Arşivlenmemiş projeler; <c>?archived=true</c> ile yalnız arşivliler.</summary>
    private static async Task<IResult> ListAsync(bool? archived, IJobStore store, CancellationToken ct)
    {
        var summaries = new List<ProjectSummary>();
        foreach (var project in archived == true ? await store.ListArchivedProjectsAsync(ct) : await store.ListProjectsAsync(ct))
        {
            summaries.Add(ProjectDetail.Of(project, await store.ListAsync(project.Id, ct), await store.ListFeaturesAsync(project.Id, ct),
                await store.LastEventAtAsync(project.Id, ct),
                await store.LastActivityAsync(project.Id, ct)).ToSummary());
        }
        return Results.Ok(summaries);
    }

    private static async Task<IResult> GetAsync(string id, IJobStore store, CancellationToken ct) =>
        await store.GetProjectAsync(id, ct) is { } project
            ? Results.Ok(ProjectDetail.Of(project, await store.ListAsync(id, ct), await store.ListFeaturesAsync(id, ct), await store.LastEventAtAsync(id, ct),
                await store.LastActivityAsync(id, ct)))
            : NotFound();

    /// <summary>
    /// Yol haritasına istek (<c>request</c>) ya da birleşmiş maddenin düzeltmesi (<c>fix</c>) ekler. Sıra: doğrulama → proje durdu mu (409)
    /// → onaylı plan var mı (409) → proje <c>merged</c> ise aktif proje sınırı (409, <c>overrideReason</c> ile aşılır; gerekçe son işe
    /// <c>kullanici</c> olayı olur) → madde yazılır → zincir ilerletilir (boştaysa tek <c>spec</c> işi). Hepsi proje oluşturmayla aynı
    /// kilidin altındadır: sınır denetimi ile ekleme arasına başka proje açılamaz.
    /// </summary>
    private static async Task<IResult> RequestAsync(string id, RequestBody? body, IJobStore store, PipelineService pipeline, EventHub hub,
        ILoggerFactory loggers, CancellationToken ct)
    {
        if (body is null)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyBody);
        }
        if (await store.GetProjectAsync(id, ct) is not { } project)
        {
            return NotFound();
        }
        var text = body.Text?.Trim();
        if (string.IsNullOrEmpty(text))
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyRequest);
        }
        if (text.Length > ApiMessages.MaxRequestLength)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.RequestTooLong);
        }
        var overrideReason = body.OverrideReason?.Trim();
        if (overrideReason is { Length: > ApiMessages.MaxOverrideReasonLength })
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.OverrideReasonTooLong);
        }

        await CreateLock.WaitAsync(ct);
        try
        {
            var jobs = await store.ListAsync(id, ct);
            var features = await store.ListFeaturesAsync(id, ct);
            var phase = jobs.Count == 0 ? (ProjectPhase?)null : ProjectPhases.Of(jobs, features);
            if (project.ArchivedAt is not null || phase is ProjectPhase.Stopped)
            {
                return Error(StatusCodes.Status409Conflict, ApiMessages.ProjectStopped);
            }
            if (!PlanApproved(jobs))
            {
                return Error(StatusCodes.Status409Conflict, ApiMessages.RoadmapNotApproved);
            }
            if (body.RefSeq is { } refSeq
                && !features.Any(f => f.Seq == refSeq && Features.StateOf(f, jobs) == FeatureState.Merged))
            {
                return Error(StatusCodes.Status400BadRequest, ApiMessages.FixNeedsMerged);
            }
            string? recordedOverride = null;
            if (phase == ProjectPhase.Merged
                && await ActiveProjectsAsync(store, await store.ListProjectsAsync(ct), ct) is { Count: >= ProjectLimits.MaxActiveProjects } active)
            {
                if (string.IsNullOrEmpty(overrideReason))
                {
                    return Results.Json(new ActiveLimitResponse(ApiMessages.ActiveLimitReached, ApiMessages.ActiveLimitRule, active),
                        statusCode: StatusCodes.Status409Conflict);
                }
                recordedOverride = overrideReason;
            }

            // İstek kalıcı: istemci bağlantıyı kapatsa da yazılır ve zincir ilerler.
            var feature = await store.AddFeatureAsync(id, body.RefSeq is null ? FeatureKind.Request : FeatureKind.Fix,
                RequestTitle(text), text, body.RefSeq, CancellationToken.None);
            if (recordedOverride is not null)
            {
                hub.Publish(await store.AppendEventAsync(jobs[0].Id, JobEndpoints.UserAgent, EventType.Status,
                    $"Sınır aşıldı: {recordedOverride}", CancellationToken.None));
            }
            try
            {
                if (await pipeline.AdvanceAsync(id, CancellationToken.None) is { } next)
                {
                    await hub.PublishStoredAsync(next.Id, CancellationToken.None);
                }
            }
            catch (Exception ex)
            {
                loggers.CreateLogger(typeof(ProjectEndpoints)).LogError(ex, "Proje {ProjectId}: istekten sonra zincir ilerletilemedi.", id);
            }
            return Results.Created($"/api/projects/{id}", FeatureView.Of(feature, await store.ListAsync(id, CancellationToken.None)));
        }
        finally
        {
            CreateLock.Release();
        }
    }

    /// <summary>Metnin ilk 40 karakteri (boşluklar tek aralığa indirilir); kelime ortasında kesilmez, kesildiyse sonuna <c>…</c> gelir.</summary>
    internal static string RequestTitle(string text)
    {
        var flat = string.Join(' ', text.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));
        if (flat.Length <= ApiMessages.MaxTitleLength)
        {
            return flat;
        }
        var cut = flat[..ApiMessages.MaxTitleLength];
        if (flat[ApiMessages.MaxTitleLength] != ' ')
        {
            var space = cut.LastIndexOf(' ');
            if (space > 0)
            {
                cut = cut[..space];
            }
        }
        return cut.TrimEnd() + "\u2026";
    }

    private static bool PlanApproved(IReadOnlyList<Job> jobs) => jobs.Any(j => j.Stage == Stage.Plan && j.Status == JobStatus.Approved);

    /// <summary>
    /// Bekleyen ya da takılmış (projenin son işi onun düşmüş veya durdurulmuş işi) maddeyi yol haritasından çıkarır. Onaylı plan yoksa 409;
    /// başka başlamış ya da birleşmiş madde 409; yok ya da zaten çıkarılmış 404. Takılmış maddede önce "Yeniden dene"nin ön denetimleri
    /// yapılır (klasör ya da depo yok, ağaç kirli: 409, madde yerinde kalır); çıkarılınca zincir sıradaki maddeye ilerletilir.
    /// </summary>
    private static async Task<IResult> DropFeatureAsync(string id, int seq, IJobStore store, PipelineService pipeline, EventHub hub,
        IGitClient git, BridgeOptions options, ILoggerFactory loggers, CancellationToken ct)
    {
        if (await store.GetProjectAsync(id, ct) is null)
        {
            return NotFound();
        }
        var jobs = await store.ListAsync(id, ct);
        if (!PlanApproved(jobs))
        {
            return Error(StatusCodes.Status409Conflict, ApiMessages.RoadmapNotApproved);
        }
        if ((await store.ListFeaturesAsync(id, ct)).FirstOrDefault(f => f.Seq == seq) is not { DroppedAt: null })
        {
            return Error(StatusCodes.Status404NotFound, ApiMessages.FeatureNotFound);
        }
        if (!jobs.Any(j => j.FeatureSeq == seq))
        {
            return await store.DropFeatureAsync(id, seq, ct)
                ? Results.NoContent()
                : Error(StatusCodes.Status409Conflict, ApiMessages.FeatureStarted);
        }

        if (jobs[0].FeatureSeq != seq || jobs[0].Status is not (JobStatus.Failed or JobStatus.Cancelled))
        {
            return Error(StatusCodes.Status409Conflict, ApiMessages.FeatureStarted);
        }
        if (JobWorker.ResolveWorkDir(options.ProjectsRoot, id) is not { } workDir || !Directory.Exists(Path.Combine(workDir, ".git")))
        {
            return Error(StatusCodes.Status409Conflict, ApiMessages.MissingRepo);
        }
        if (!await git.IsCleanAsync(workDir, ct))
        {
            return Error(StatusCodes.Status409Conflict, ApiMessages.DirtyTree);
        }
        // Atlama kalıcı: istemci bağlantıyı kapatsa da yazılır ve zincir ilerler.
        if (!await store.DropFeatureAsync(id, seq, CancellationToken.None))
        {
            return Error(StatusCodes.Status409Conflict, ApiMessages.FeatureStarted);
        }
        try
        {
            if (await pipeline.AdvanceAsync(id, CancellationToken.None) is { } next)
            {
                await hub.PublishStoredAsync(next.Id, CancellationToken.None);
            }
        }
        catch (Exception ex)
        {
            loggers.CreateLogger(typeof(ProjectEndpoints)).LogError(ex, "Proje {ProjectId}: madde çıkarıldıktan sonra zincir ilerletilemedi.", id);
        }
        return Results.NoContent();
    }

    private static async Task<IResult> StreamAsync(string id, HttpContext context, IJobStore store, EventHub hub,
        IOptions<JsonOptions> jsonOptions, CancellationToken ct)
    {
        if (await store.GetProjectAsync(id, ct) is null)
        {
            return NotFound();
        }
        var serializer = jsonOptions.Value.SerializerOptions;
        var stages = (await store.ListAsync(id, ct)).ToDictionary(j => j.Id, j => (j.Stage, j.FeatureSeq));
        await ServerSentEvents.WriteAsync(context, hub.SubscribeProjectAsync(id, ServerSentEvents.LastEventId(context), ct), async e =>
        {
            if (!stages.TryGetValue(e.JobId, out var job))
            {
                var stored = (await store.GetAsync(e.JobId, ct))!;
                job = (stored.Stage, stored.FeatureSeq);
                stages[e.JobId] = job;
            }
            return Format(e, job.Stage, job.FeatureSeq, serializer);
        }, ct);
        return Results.Empty;
    }

    private static string Format(BridgeEvent e, Stage stage, int? featureSeq, JsonSerializerOptions options)
    {
        var data = JsonSerializer.Serialize(new
        {
            jobId = e.JobId,
            seq = e.Seq,
            ts = e.Ts,
            agent = e.Agent,
            type = e.Type,
            text = e.Text,
            stage,
            globalId = e.GlobalId,
            featureSeq,
        }, options);
        return $"id: {e.GlobalId}\nevent: {Names.Of(e.Type)}\ndata: {data}\n\n";
    }
}
