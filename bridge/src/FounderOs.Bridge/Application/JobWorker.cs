using System.Text;
using FounderOs.Bridge.Domain;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Application;

/// <summary>Kuyruktan sırayla iş alır; aynı anda tek koşu.</summary>
public sealed class JobWorker(
    IJobStore store,
    EventHub hub,
    JobQueue queue,
    IAgentRunner runner,
    BridgeOptions options,
    ILogger<JobWorker> logger) : BackgroundService
{
    public const string BridgeAgent = "kopru";
    public const string RestartedMessage = "Köprü yeniden başladı, koşu yarıda kaldı.";
    public const string InvalidProjectMessage = "Proje kimliği geçersiz.";
    public static readonly IReadOnlyList<string> ResearchTools = ["Read", "Glob", "Grep", "WebSearch", "WebFetch"];

    private const int MaxStderr = 500;
    private const int MaxEventText = 2000;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);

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
        }
        foreach (var job in await store.ListByStatusAsync(JobStatus.Queued, ct))
        {
            queue.Enqueue(job.Id);
        }
    }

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
            if (await MoveAsync(id, JobStatus.Queued, JobStatus.Running, new JobPatch(), EventType.Status, "Araştırma koşusu başladı.") is null)
            {
                return;
            }

            var workDir = ResolveWorkDir(options.ProjectsRoot, job.ProjectId);
            if (workDir is null)
            {
                await FailAsync(id, null, InvalidProjectMessage);
                return;
            }
            Directory.CreateDirectory(workDir);

            await RunAsync(job, workDir, runToken, stoppingToken);
        }
        finally
        {
            queue.EndRun(id);
        }
    }

    private async Task RunAsync(Job job, string workDir, CancellationToken runToken, CancellationToken stoppingToken)
    {
        var parser = new StreamJsonParser();
        string? sessionId = null;
        ParsedLine? final = null;
        int exitCode = -1;
        string? failure = null;
        var systemFile = WriteSystemPrompt(options, job.Id);
        try
        {
            var spec = new AgentRunSpec(workDir, job.Input, ResearchTools, ResearchTools, [], systemFile, options.RunTimeout);
            exitCode = await runner.RunAsync(spec, async line =>
            {
                foreach (var parsed in parser.Parse(line))
                {
                    sessionId ??= parsed.SessionId;
                    if (parsed.IsFinal)
                    {
                        final = parsed;
                    }
                    hub.Publish(await store.AppendEventAsync(job.Id, parsed.Agent, parsed.Type, parsed.Text, CancellationToken.None));
                }
            }, runToken);
        }
        catch (TimeoutException)
        {
            failure = $"Koşu {options.RunTimeout.TotalMinutes:0} dakikayı aştı ve durduruldu.";
        }
        catch (OperationCanceledException) when (!stoppingToken.IsCancellationRequested)
        {
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.Cancelled, new JobPatch(SessionId: sessionId), EventType.Status, "Koşu iptal edildi.");
            return;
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
            var result = final.FullResult ?? final.Text;
            var outDir = Path.Combine(workDir, "cikti");
            Directory.CreateDirectory(outDir);
            await File.WriteAllTextAsync(Path.Combine(outDir, $"arastirma-{job.Id}.md"), result, Utf8NoBom, CancellationToken.None);
            await MoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(SessionId: sessionId, Result: result), EventType.Gate, "kapsam");
            return;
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
        await FailAsync(job.Id, sessionId, failure);
    }

    private Task<BridgeEvent?> FailAsync(Guid id, string? sessionId, string error) =>
        MoveAsync(id, JobStatus.Running, JobStatus.Failed, new JobPatch(SessionId: sessionId, Error: error), EventType.Error,
            error.Length > MaxEventText ? string.Concat(error.AsSpan(0, MaxEventText - 1), "…") : error);

    private async Task<BridgeEvent?> MoveAsync(Guid id, JobStatus from, JobStatus to, JobPatch patch, EventType type, string text)
    {
        // Durum yazmaları kapanışta da tamamlansın diye iptal edilmez.
        var e = await store.TryMoveAsync(id, from, to, patch, BridgeAgent, type, text, CancellationToken.None);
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

    /// <summary>`degismez-kurallar.md` + boş satır + `arastirmaci.md` → geçici klasörde BOM'suz UTF-8 dosya.</summary>
    public static string WriteSystemPrompt(BridgeOptions options, Guid jobId)
    {
        var rules = File.ReadAllText(Path.Combine(options.RolesDir, "degismez-kurallar.md"), Encoding.UTF8);
        var researcher = File.ReadAllText(Path.Combine(options.RolesDir, "arastirmaci.md"), Encoding.UTF8);
        Directory.CreateDirectory(options.TempDir);
        var path = Path.Combine(options.TempDir, $"{jobId}-system.md");
        File.WriteAllText(path, rules.TrimEnd() + "\n\n" + researcher, Utf8NoBom);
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
