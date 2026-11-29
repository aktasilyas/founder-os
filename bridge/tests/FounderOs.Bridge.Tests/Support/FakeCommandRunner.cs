using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// Komutları kaydeder; sonucu <see cref="Handler"/> belirler. Yoksa çıkış 0 ve boş çıktı; <c>flutter test</c> için gerçek biçimde olumlu
/// nihai özet (<see cref="PassingTestOutput"/>), çünkü özetsiz test adımı geçmez (F0-5).
/// </summary>
public sealed class FakeCommandRunner : ICommandRunner
{
    private readonly object _lock = new();
    private readonly List<string> _calls = [];

    /// <summary>Çalışma klasörü ve "flutter test" gibi komut metni verilir; istisna da atabilir.</summary>
    public Func<string, string, CommandResult>? Handler { get; set; }

    public const string PassingTestOutput = "00:01 +3: All tests passed!\n";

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
        return Handler?.Invoke(workDir, command) ?? new CommandResult(0, command == "flutter test" ? PassingTestOutput : "");
    }
}
