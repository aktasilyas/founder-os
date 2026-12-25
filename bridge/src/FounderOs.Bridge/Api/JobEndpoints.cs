using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.AspNetCore.Http.Json;
using Microsoft.Extensions.Options;

namespace FounderOs.Bridge.Api;

public static class JobEndpoints
{
    public const string UserAgent = "kullanici";
    public const string ApproveAction = "approve";
    public const string ReviseAction = "revise";
    public const string RejectAction = "reject";
    private static readonly TimeSpan CancelWait = TimeSpan.FromSeconds(10);

    public static void MapJobEndpoints(this IEndpointRouteBuilder app)
    {
        var jobs = app.MapGroup("/api/jobs");
        // K1'in iş açma ucu kalktı; iş yalnız proje ve zincir üzerinden doğar. Aynı yolda GET olduğu için yol eşleşir ve
        // çerçeve 405 dönerdi; sözleşme 404 istediği için açıkça eşlenir.
        jobs.MapPost("", () => Results.NotFound(new ErrorResponse(ApiMessages.JobCreationRemoved)));
        jobs.MapGet("", ListAsync);
        jobs.MapGet("{id:guid}", GetAsync);
        jobs.MapGet("{id:guid}/events", StreamAsync);
        jobs.MapPost("{id:guid}/decision", DecideAsync);
        jobs.MapPost("{id:guid}/cancel", CancelAsync);
        jobs.MapPost("{id:guid}/retry", RetryAsync);
    }

    private static IResult BadRequest(string message) => Results.BadRequest(new ErrorResponse(message));

    private static IResult NotFound() => Results.NotFound(new ErrorResponse(ApiMessages.JobNotFound));

    private static IResult Conflict(string message) => Results.Conflict(new ErrorResponse(message));

    private static async Task<IResult> ListAsync(string? projectId, IJobStore store, CancellationToken ct) =>
        Results.Ok(await store.ListAsync(string.IsNullOrEmpty(projectId) ? null : projectId, ct));

    private static async Task<IResult> GetAsync(Guid id, IJobStore store, CancellationToken ct) =>
        await store.GetAsync(id, ct) is { } job ? Results.Ok(job) : NotFound();

    private static async Task<IResult> DecideAsync(Guid id, DecisionRequest? body, IJobStore store, EventHub hub,
        PipelineService pipeline, ILoggerFactory loggers, BridgeOptions options, HttpContext http, CancellationToken ct)
    {
        // Savunma katmanı, kimlik doğrulaması değil: yalnız bağlantı adresine bakar, başlık okumaz.
        if (!options.AllowLocalDecisions
            && LocalRequest.IsLocal(http.Connection.RemoteIpAddress, http.Connection.LocalIpAddress))
        {
            return Results.Json(new ErrorResponse(ApiMessages.LocalDecisionRejected), statusCode: StatusCodes.Status403Forbidden);
        }
        if (await store.GetAsync(id, ct) is not { } decided)
        {
            return NotFound();
        }
        // `action` varsa o geçerli; yoksa eski istemcinin `approve` bool'u.
        var action = body?.Action ?? (body?.Approve is { } approve ? (approve ? ApproveAction : RejectAction) : null);
        if (action is null)
        {
            return BadRequest(ApiMessages.MissingDecision);
        }
        var note = string.IsNullOrWhiteSpace(body!.Note) ? null : body.Note.Trim();
        JobStatus to;
        string text;
        switch (action)
        {
            case ApproveAction:
                to = JobStatus.Approved;
                text = note is null ? "Onaylandı." : $"Onaylandı: {note}";
                break;
            case RejectAction:
                if (note is null)
                {
                    return BadRequest(ApiMessages.EmptyRejectionNote);
                }
                to = JobStatus.Rejected;
                text = $"Reddedildi: {note}";
                break;
            case ReviseAction:
                if (note is null)
                {
                    return BadRequest(ApiMessages.EmptyRevisionNote);
                }
                // Maddesiz eski (K4) inceleme kapısında düzeltme işi açılmaz; iş kapıda kalır.
                if (decided.Stage is not (Stage.Scope or Stage.Plan) && decided.FeatureSeq is null)
                {
                    return Conflict(ApiMessages.RevisionNotAllowed);
                }
                to = JobStatus.Revised;
                text = $"Düzeltme istendi: {note}";
                break;
            default:
                return BadRequest(ApiMessages.InvalidDecision);
        }

        var e = await store.TryMoveAsync(id, JobStatus.WaitingGate, to, new JobPatch(DecisionNote: note), UserAgent, EventType.Status, text, ct);
        if (e is null)
        {
            return Conflict(ApiMessages.NotWaitingDecision);
        }
        hub.Publish(e);
        if (to != JobStatus.Rejected)
        {
            // Onay ve düzelt kalıcı; zincir istemci bağlantıyı kapatsa da ilerler. Hata olursa açılış kurtarması ilerletir.
            try
            {
                if (await pipeline.AdvanceAsync(decided.ProjectId, CancellationToken.None) is { } next)
                {
                    await hub.PublishStoredAsync(next.Id, CancellationToken.None);
                }
            }
            catch (Exception ex)
            {
                loggers.CreateLogger(typeof(JobEndpoints)).LogError(ex, "Proje {ProjectId}: onaydan sonra zincir ilerletilemedi.", decided.ProjectId);
            }
        }
        return Results.Ok(await store.GetAsync(id, ct));
    }

    /// <summary>
    /// İş projenin son işiyse ve <c>failed</c>/<c>cancelled</c> ise yeni iş açar (<see cref="PipelineService.RetryOf"/>): aynı aşama;
    /// madde, neden, not, model ve dal taşınır, tur sayacı sıfırlanmaz. Düzeltilebilir sorunla düşen doğrulama ise maddenin dalında
    /// geliştiriciye döner (<c>Develop</c>/<c>UserFix</c>, gövdedeki <c>note</c> ya da varsayılan not). Düşen maddeli geliştirme de notla
    /// denenirse aynı dalda <c>UserFix</c> olur; dalı depoda yoksa not yok sayılır. <see cref="IJobStore.CreateNextAsync"/>
    /// "son iş" denetimini yazma transaction'ında yapar; eşzamanlı iki deneme tek iş açar.
    /// </summary>
    private static async Task<IResult> RetryAsync(Guid id, HttpContext http, IJobStore store, EventHub hub, JobQueue queue, IGitClient git,
        BridgeOptions options, IOptions<JsonOptions> jsonOptions, CancellationToken ct)
    {
        if (await store.GetAsync(id, ct) is not { } job)
        {
            return NotFound();
        }
        var (note, bodyError) = await ReadRetryNoteAsync(http, jsonOptions.Value.SerializerOptions, ct);
        if (bodyError is not null)
        {
            return bodyError;
        }
        if (job.Status is JobStatus.Failed or JobStatus.Cancelled)
        {
            // Klasör yoksa ya da depo değilse iş açılmaz (açılsa işçi onu hemen düşürürdü); kirli ağaçta da açılmaz.
            if (JobWorker.ResolveWorkDir(options.ProjectsRoot, job.ProjectId) is not { } workDir
                || !Directory.Exists(Path.Combine(workDir, ".git")))
            {
                return Conflict(ApiMessages.MissingRepo);
            }
            if (!await git.IsCleanAsync(workDir, ct))
            {
                return Conflict(ApiMessages.DirtyTree);
            }
            // Not dal uydurmaz: dal yalnız kayıttaysa (geliştirme dal açılmadan düştü) iş notsuz denemedeki gibi açılır.
            if (note is not null && PipelineService.AcceptsDeveloperNote(job)
                && !await JobWorker.HasBranchAsync(git, workDir, job.Branch!, ct))
            {
                note = null;
            }
        }
        if (job.Status is not (JobStatus.Failed or JobStatus.Cancelled)
            || await store.CreateNextAsync(id, PipelineService.RetryOf(job, note), CancellationToken.None) is not { } retried)
        {
            return Conflict(ApiMessages.NotRetryable);
        }
        queue.Enqueue(retried.Id);
        await hub.PublishStoredAsync(retried.Id, CancellationToken.None);
        return Results.Created($"/api/jobs/{retried.Id}", retried);
    }

    /// <summary>
    /// Gövde isteğe bağlıdır: yoksa, boşsa ya da <c>note</c> boşsa not yok. İçerik türüne bakılmaz (eski istemci gövdesiz gönderir).
    /// Geçersiz JSON ve <see cref="ApiMessages.MaxRetryNoteLength"/> üstü not 400, okuma sırasında gövde sınırının aşılması 413 döner.
    /// </summary>
    private static async Task<(string? Note, IResult? Error)> ReadRetryNoteAsync(HttpContext http, JsonSerializerOptions serializer,
        CancellationToken ct)
    {
        using var reader = new StreamReader(http.Request.Body);
        string text;
        try
        {
            text = await reader.ReadToEndAsync(ct);
        }
        catch (BadHttpRequestException ex) when (ex.StatusCode == StatusCodes.Status413PayloadTooLarge)
        {
            return (null, Results.Json(new ErrorResponse(ApiMessages.RequestBodyTooLarge), statusCode: StatusCodes.Status413PayloadTooLarge));
        }
        if (string.IsNullOrWhiteSpace(text))
        {
            return (null, null);
        }
        RetryRequest? body;
        try
        {
            body = JsonSerializer.Deserialize<RetryRequest>(text, serializer);
        }
        catch (JsonException)
        {
            return (null, BadRequest(ApiMessages.InvalidRetryBody));
        }
        var note = string.IsNullOrWhiteSpace(body?.Note) ? null : body.Note.Trim();
        return note is { Length: > ApiMessages.MaxRetryNoteLength } ? (null, BadRequest(ApiMessages.RetryNoteTooLong)) : (note, null);
    }

    private static async Task<IResult> CancelAsync(Guid id, IJobStore store, EventHub hub, JobQueue queue, CancellationToken ct)
    {
        if (await store.GetAsync(id, ct) is null)
        {
            return NotFound();
        }
        var e = await store.TryMoveAsync(id, JobStatus.Queued, JobStatus.Cancelled, new JobPatch(), UserAgent, EventType.Status, "İptal edildi.", ct);
        if (e is not null)
        {
            hub.Publish(e);
            return Results.Ok(await store.GetAsync(id, ct));
        }
        if (!queue.TryCancel(id))
        {
            return Conflict(ApiMessages.NotCancellable);
        }
        // Koşan işi işçi durdurur; durum değişene dek kısa süre beklenir.
        var deadline = DateTime.UtcNow + CancelWait;
        var job = await store.GetAsync(id, ct);
        while (job is { Status: JobStatus.Running } && DateTime.UtcNow < deadline)
        {
            await Task.Delay(50, ct);
            job = await store.GetAsync(id, ct);
        }
        return Results.Ok(job);
    }

    private static async Task<IResult> StreamAsync(Guid id, HttpContext context, IJobStore store, EventHub hub,
        IOptions<JsonOptions> jsonOptions, CancellationToken ct)
    {
        if (await store.GetAsync(id, ct) is null)
        {
            return NotFound();
        }
        var serializer = jsonOptions.Value.SerializerOptions;
        await ServerSentEvents.WriteAsync(context, hub.SubscribeAsync(id, ServerSentEvents.LastEventId(context), ct),
            e => ValueTask.FromResult(Format(e, serializer)), ct);
        return Results.Empty;
    }

    private static string Format(BridgeEvent e, JsonSerializerOptions options)
    {
        var data = JsonSerializer.Serialize(new { jobId = e.JobId, seq = e.Seq, ts = e.Ts, agent = e.Agent, type = e.Type, text = e.Text }, options);
        return $"id: {e.Seq}\nevent: {Names.Of(e.Type)}\ndata: {data}\n\n";
    }
}
