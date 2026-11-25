using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>Verilen satırları sırayla oynatır; çıkış kodu, gecikme, bekletme ve istisna ayarlanabilir.</summary>
public sealed class FakeAgentRunner : IAgentRunner
{
    private readonly object _lock = new();
    private readonly List<AgentRunSpec> _specs = [];

    public IReadOnlyList<string> Lines { get; set; } = [];

    public int ExitCode { get; set; }

    public TimeSpan DelayPerLine { get; set; } = TimeSpan.Zero;

    /// <summary>Doluysa ilk satırdan sonra bu görev bitene dek bekler.</summary>
    public Task? HoldAfterFirstLine { get; set; }

    public Exception? ThrowAfterLines { get; set; }

    public string LastStderr { get; set; } = "";

    public int Running;

    public IReadOnlyList<AgentRunSpec> Specs
    {
        get
        {
            lock (_lock)
            {
                return [.. _specs];
            }
        }
    }

    public async Task<int> RunAsync(AgentRunSpec spec, Func<string, Task> onStdoutLine, CancellationToken ct)
    {
        lock (_lock)
        {
            _specs.Add(spec);
        }
        Interlocked.Increment(ref Running);
        try
        {
            var first = true;
            foreach (var line in Lines)
            {
                ct.ThrowIfCancellationRequested();
                if (DelayPerLine > TimeSpan.Zero)
                {
                    await Task.Delay(DelayPerLine, ct);
                }
                await onStdoutLine(line);
                if (first && HoldAfterFirstLine is not null)
                {
                    await HoldAfterFirstLine.WaitAsync(ct);
                }
                first = false;
            }
            if (ThrowAfterLines is not null)
            {
                throw ThrowAfterLines;
            }
            return ExitCode;
        }
        finally
        {
            Interlocked.Decrement(ref Running);
        }
    }
}
