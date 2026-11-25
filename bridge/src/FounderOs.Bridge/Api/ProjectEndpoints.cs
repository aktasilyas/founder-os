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
    }

    private static IResult Error(int status, string message) => Results.Json(new ErrorResponse(message), statusCode: status);

    private static IResult NotFound() => Error(StatusCodes.Status404NotFound, ApiMessages.ProjectNotFound);

    /// <summary>
    /// Sıra: doğrulama → kimlik var mı (409) → klasör şablondan kurulur (doluysa 409, kurulamazsa 500, kayıt yazılmaz)
    /// → proje ve ilk iş tek transaction'da yazılır (yazılamazsa kurulan klasör silinir) → iş kuyruğa girer.
    /// Böylece işçi klasörsüz iş görmez, klasörsüz proje kaydı ya da kayıtsız klasör kalmaz.
    /// </summary>
    private static async Task<IResult> CreateAsync(CreateProjectRequest? body, IJobStore store, JobQueue queue,
        ProjectScaffolder scaffolder, BridgeOptions options, CancellationToken ct)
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
        var id = body.Id!;
        var idea = body.Idea;

        await CreateLock.WaitAsync(ct);
        try
        {
            if (await store.GetProjectAsync(id, ct) is not null)
            {
                return Error(StatusCodes.Status409Conflict, ApiMessages.ProjectExists);
            }
            try
            {
                await scaffolder.CreateAsync(workDir, name, idea, ct);
            }
            catch (InvalidOperationException ex) when (ex.Message == ProjectScaffolder.FolderExistsMessage)
            {
                return Error(StatusCodes.Status409Conflict, ApiMessages.FolderExists);
            }
            catch (Exception ex) when (ex is GitException or IOException or UnauthorizedAccessException or InvalidOperationException)
            {
                return Error(StatusCodes.Status500InternalServerError, $"{ApiMessages.ScaffoldFailed}: {ex.Message}");
            }

            // Klasör kuruldu: kayıt istemci bağlantıyı kapatsa da yazılır.
            (Project Project, Job FirstJob)? created;
            try
            {
                created = await store.CreateProjectAsync(id, name, idea, CancellationToken.None);
            }
            catch
            {
                ProjectScaffolder.TryDelete(workDir);
                throw;
            }
            if (created is not { } pair)
            {
                ProjectScaffolder.TryDelete(workDir);
                return Error(StatusCodes.Status409Conflict, ApiMessages.ProjectExists);
            }
            queue.Enqueue(pair.FirstJob.Id);
            return Results.Created($"/api/projects/{id}", ProjectDetail.Of(pair.Project, [pair.FirstJob]));
        }
        finally
        {
            CreateLock.Release();
        }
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
            summaries.Add(ProjectDetail.Of(project, await store.ListAsync(project.Id, ct)).ToSummary());
        }
        return Results.Ok(summaries);
    }

    private static async Task<IResult> GetAsync(string id, IJobStore store, CancellationToken ct) =>
        await store.GetProjectAsync(id, ct) is { } project
            ? Results.Ok(ProjectDetail.Of(project, await store.ListAsync(id, ct)))
            : NotFound();

    private static async Task<IResult> StreamAsync(string id, HttpContext context, IJobStore store, EventHub hub,
        IOptions<JsonOptions> jsonOptions, CancellationToken ct)
    {
        if (await store.GetProjectAsync(id, ct) is null)
        {
            return NotFound();
        }
        var serializer = jsonOptions.Value.SerializerOptions;
        var stages = (await store.ListAsync(id, ct)).ToDictionary(j => j.Id, j => j.Stage);
        await ServerSentEvents.WriteAsync(context, hub.SubscribeProjectAsync(id, ServerSentEvents.LastEventId(context), ct), async e =>
        {
            if (!stages.TryGetValue(e.JobId, out var stage))
            {
                stage = (await store.GetAsync(e.JobId, ct))!.Stage;
                stages[e.JobId] = stage;
            }
            return Format(e, stage, serializer);
        }, ct);
        return Results.Empty;
    }

    private static string Format(BridgeEvent e, Stage stage, JsonSerializerOptions options)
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
        }, options);
        return $"id: {e.GlobalId}\nevent: {Names.Of(e.Type)}\ndata: {data}\n\n";
    }
}
