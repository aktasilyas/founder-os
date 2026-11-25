namespace FounderOs.Bridge.Application;

/// <summary>Bir komutun sonucu; <see cref="Output"/> stdout ve stderr birleşik (UTF-8).</summary>
public sealed record CommandResult(int ExitCode, string Output);

/// <summary>Kabuksuz komut koşar. Süre dolarsa süreç ağacı durdurulur ve <see cref="TimeoutException"/> atılır.</summary>
public interface ICommandRunner
{
    Task<CommandResult> RunAsync(string workDir, string file, IReadOnlyList<string> args, TimeSpan timeout, CancellationToken ct);
}
