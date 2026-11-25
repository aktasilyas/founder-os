namespace FounderOs.Bridge.Application;

public sealed record AgentRunSpec(
    string WorkingDirectory,
    string Prompt,
    IReadOnlyList<string> AllowedTools,
    string SystemPromptFile,
    TimeSpan Timeout);

public interface IAgentRunner
{
    /// <summary>
    /// Koşuyu başlatır, her stdout satırını sırayla iletir, çıkış kodunu döner.
    /// Süre dolarsa <see cref="TimeoutException"/>, iptalde <see cref="OperationCanceledException"/> fırlatır.
    /// </summary>
    Task<int> RunAsync(AgentRunSpec spec, Func<string, Task> onStdoutLine, CancellationToken ct);

    string LastStderr { get; }
}
