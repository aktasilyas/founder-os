using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using Microsoft.AspNetCore.Http.Json;
using Microsoft.Extensions.Options;

namespace FounderOs.Bridge.Api;

public static class JobEndpoints
{
    public const string UserAgent = "kullanici";
    private static readonly TimeSpan PingInterval = TimeSpan.FromSeconds(15);
    private static readonly TimeSpan CancelWait = TimeSpan.FromSeconds(10);

    public static void MapJobEndpoints(this IEndpointRouteBuilder app)
    {
        var jobs = app.MapGroup("/api/jobs");
        jobs.MapPost("", CreateAsync);
        jobs.MapGet("", ListAsync);
        jobs.MapGet("{id:guid}", GetAsync);
        jobs.MapGet("{id:guid}/events", StreamAsync);
        jobs.MapPost("{id:guid}/decision", DecideAsync);
        jobs.MapPost("{id:guid}/cancel", CancelAsync);
    }

    private static IResult BadRequest(string message) => Results.BadRequest(new ErrorResponse(message));

    private static IResult NotFound() => Results.NotFound(new ErrorResponse(ApiMessages.JobNotFound));

    private static IResult Conflict(string message) => Results.Conflict(new ErrorResponse(message));

    private static async Task<IResult> CreateAsync(CreateJobRequest? body, IJobStore store, JobQueue queue,
        ProjectScaffolder scaffolder, BridgeOptions options, CancellationToken ct)
    {
        if (body is null)
        {
            return BadRequest(ApiMessages.EmptyBody);
        }
        if (!ProjectId.IsValid(body.ProjectId))
        {
            return BadRequest(ApiMessages.InvalidProject);
        }
        // K1 yolu yalnız araştırma işi açar; diğer aşamalar zincirden doğar (Görev 4-5).
        if (!Names.TryParse<Stage>(body.Stage, out var stage) || stage != Stage.Research)
        {
            return BadRequest(ApiMessages.UnknownStage);
        }
        if (string.IsNullOrWhiteSpace(body.Input))
        {
            return BadRequest(ApiMessages.EmptyInput);
        }
        if (body.Input.Length > ApiMessages.MaxInputLength)
        {
            return BadRequest(ApiMessages.InputTooLong);
        }

        // İşçi proje klasörünü açmaz; bu geçici K1 yolu klasör yoksa şablondan kurar (Görev 5'te proje ucu yapacak).
        var workDir = JobWorker.ResolveWorkDir(options.ProjectsRoot, body.ProjectId!);
        if (workDir is null)
        {
            return BadRequest(ApiMessages.InvalidProject);
        }
        if (!Directory.Exists(workDir))
        {
            try
            {
                await scaffolder.CreateAsync(workDir, body.ProjectId!, body.Input, ct);
            }
            catch (InvalidOperationException) when (Directory.Exists(workDir))
            {
                // Eşzamanlı bir istek klasörü bu arada açtı.
            }
        }

        var job = await store.CreateAsync(body.ProjectId!, stage, body.Input, ct);
        queue.Enqueue(job.Id);
        return Results.Created($"/api/jobs/{job.Id}", job);
    }

    private static async Task<IResult> ListAsync(string? projectId, IJobStore store, CancellationToken ct) =>
        Results.Ok(await store.ListAsync(string.IsNullOrEmpty(projectId) ? null : projectId, ct));

    private static async Task<IResult> GetAsync(Guid id, IJobStore store, CancellationToken ct) =>
        await store.GetAsync(id, ct) is { } job ? Results.Ok(job) : NotFound();

    private static async Task<IResult> DecideAsync(Guid id, DecisionRequest? body, IJobStore store, EventHub hub, CancellationToken ct)
    {
        if (await store.GetAsync(id, ct) is null)
        {
            return NotFound();
        }
        if (body?.Approve is not { } approve)
        {
            return BadRequest(ApiMessages.MissingDecision);
        }
        var note = string.IsNullOrWhiteSpace(body.Note) ? null : body.Note.Trim();
        if (!approve && note is null)
        {
            return BadRequest(ApiMessages.EmptyRejectionNote);
        }

        var to = approve ? JobStatus.Approved : JobStatus.Rejected;
        var text = approve ? (note is null ? "Onaylandı." : $"Onaylandı: {note}") : $"Reddedildi: {note}";
        var e = await store.TryMoveAsync(id, JobStatus.WaitingGate, to, new JobPatch(DecisionNote: note), UserAgent, EventType.Status, text, ct);
        if (e is null)
        {
            return Conflict(ApiMessages.NotWaitingDecision);
        }
        hub.Publish(e);
        return Results.Ok(await store.GetAsync(id, ct));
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
        var lastId = long.TryParse(context.Request.Headers["Last-Event-ID"].ToString(), out var parsed) && parsed > 0 ? parsed : 0;

        var response = context.Response;
        response.ContentType = "text/event-stream; charset=utf-8";
        response.Headers.CacheControl = "no-cache";
        response.Headers["X-Accel-Buffering"] = "no";
        await response.Body.FlushAsync(ct);

        var serializer = jsonOptions.Value.SerializerOptions;
        var events = hub.SubscribeAsync(id, lastId, ct).GetAsyncEnumerator(ct);
        Task<bool>? pending = null;
        try
        {
            while (true)
            {
                pending ??= events.MoveNextAsync().AsTask();
                var finished = await Task.WhenAny(pending, Task.Delay(PingInterval, ct));
                if (finished != pending)
                {
                    await response.WriteAsync(": ping\n\n", ct);
                    await response.Body.FlushAsync(ct);
                    continue;
                }
                var hasNext = await pending;
                pending = null;
                if (!hasNext)
                {
                    break;
                }
                await response.WriteAsync(Format(events.Current, serializer), ct);
                await response.Body.FlushAsync(ct);
            }
        }
        catch (OperationCanceledException)
        {
            // İstemci bağlantıyı kapattı.
        }
        finally
        {
            if (pending is not null)
            {
                try
                {
                    await pending;
                }
                catch (OperationCanceledException)
                {
                }
            }
            await events.DisposeAsync();
        }
        return Results.Empty;
    }

    private static string Format(BridgeEvent e, JsonSerializerOptions options)
    {
        var data = JsonSerializer.Serialize(new { jobId = e.JobId, seq = e.Seq, ts = e.Ts, agent = e.Agent, type = e.Type, text = e.Text }, options);
        return $"id: {e.Seq}\nevent: {Names.Of(e.Type)}\ndata: {data}\n\n";
    }
}
