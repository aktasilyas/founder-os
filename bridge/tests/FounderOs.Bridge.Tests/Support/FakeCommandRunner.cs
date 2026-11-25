using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>Komutları kaydeder; sonucu <see cref="Handler"/> belirler (yoksa çıkış 0, boş çıktı).</summary>
public sealed class FakeCommandRunner : ICommandRunner
{
    private readonly object _lock = new();
    private readonly List<string> _calls = [];

    /// <summary>Çalışma klasörü ve "flutter test" gibi komut metni verilir; istisna da atabilir.</summary>
    public Func<string, string, CommandResult>? Handler { get; set; }

    /// <summary>Doluysa her komut bu görev bitene dek bekler (iptal sınaması).</summary>
    public Task? Hold { get; set; }

    public IReadOnlyList<string> Calls
    {
        get
        {
            lock (_lock)
            {
                return [.. _calls];
            }
        }
    }

    public async Task<CommandResult> RunAsync(string workDir, string file, IReadOnlyList<string> args, TimeSpan timeout, CancellationToken ct)
    {
        var command = string.Join(' ', [file, .. args]);
        lock (_lock)
        {
            _calls.Add(command);
        }
        if (Hold is not null)
        {
            await Hold.WaitAsync(ct);
        }
        return Handler?.Invoke(workDir, command) ?? new CommandResult(0, "");
    }
}
