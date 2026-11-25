namespace FounderOs.Bridge.Application;

/// <param name="Tools">`--tools`: koşuda var olan yerleşik araçlar; listede olmayan araç (ör. `Agent`, `ToolSearch`) hiç yüklenmez.</param>
/// <param name="AllowedTools">`--allowedTools`: izin kuralları; yalnız izin isteyen çağrıları açar (ör. `Bash(flutter *)`).</param>
/// <param name="Model">`--model`: takma ad ya da tam model adı; null ise bayrak yazılmaz (abonelik varsayılanı).</param>
/// <param name="DisallowedTools">`--disallowedTools`: reddedilen kurallar; boşsa bayrak yazılmaz.</param>
public sealed record AgentRunSpec(
    string WorkingDirectory,
    string Prompt,
    IReadOnlyList<string> Tools,
    IReadOnlyList<string> AllowedTools,
    IReadOnlyList<string> DisallowedTools,
    string SystemPromptFile,
    TimeSpan Timeout,
    string? Model = null);

public interface IAgentRunner
{
    /// <summary>
    /// Koşuyu başlatır, her stdout satırını sırayla iletir, çıkış kodunu döner.
    /// Süre dolarsa <see cref="TimeoutException"/>, iptalde <see cref="OperationCanceledException"/> fırlatır.
    /// </summary>
    Task<int> RunAsync(AgentRunSpec spec, Func<string, Task> onStdoutLine, CancellationToken ct);

    string LastStderr { get; }
}
