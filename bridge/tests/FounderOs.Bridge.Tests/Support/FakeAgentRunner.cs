using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Tests.Support;

/// <summary>Bir koşu için senaryo: boş alanlar koşucunun genel ayarlarını kullanır. <see cref="Act"/> çalışma klasörüyle, satırlardan önce çağrılır.</summary>
public sealed record RunScript(IReadOnlyList<string>? Lines = null, int? ExitCode = null, Action<string>? Act = null, Task? HoldAfterFirstLine = null);

/// <summary>Verilen satırları sırayla oynatır; çıkış kodu, gecikme, bekletme ve istisna ayarlanabilir.</summary>
public sealed class FakeAgentRunner : IAgentRunner
{
    /// <summary>Rol dosyası adları (<c>degismez-kurallar.md</c> hariç).</summary>
    public static readonly IReadOnlyList<string> Roles = ["arastirmaci.md", "sef.md", "gelistirici.md", "inceleyici.md"];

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

    /// <summary>Doluysa her koşu için çağrılır; null dönerse genel ayarlar geçerli.</summary>
    public Func<AgentRunSpec, RunScript?>? Script { get; set; }

    /// <summary>Koşunun rol dosyası adı: sistem istemi dosyasının hangi rol dosyasıyla bittiğine bakar.</summary>
    public static string RoleOf(AgentRunSpec spec)
    {
        var text = File.ReadAllText(spec.SystemPromptFile);
        foreach (var role in Roles)
        {
            var roleText = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "roles", role));
            if (text.EndsWith(roleText, StringComparison.Ordinal))
            {
                return role;
            }
        }
        return "?";
    }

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
            var script = Script?.Invoke(spec);
            script?.Act?.Invoke(spec.WorkingDirectory);
            var hold = script?.HoldAfterFirstLine ?? HoldAfterFirstLine;
            var first = true;
            foreach (var line in script?.Lines ?? Lines)
            {
                ct.ThrowIfCancellationRequested();
                if (DelayPerLine > TimeSpan.Zero)
                {
                    await Task.Delay(DelayPerLine, ct);
                }
                await onStdoutLine(line);
                if (first && hold is not null)
                {
                    await hold.WaitAsync(ct);
                }
                first = false;
            }
            if (ThrowAfterLines is not null)
            {
                throw ThrowAfterLines;
            }
            return script?.ExitCode ?? ExitCode;
        }
        finally
        {
            Interlocked.Decrement(ref Running);
        }
    }
}
