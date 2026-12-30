using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// `claude -p` sürecini başlatır; istemi stdin'den verir, stdout'u satır satır iletir. Başlattığı her süreç
/// köprüyle yaşayan tek bir <see cref="ChildProcessJob"/>'a eklenir: köprü sert biçimde ölse de çocuk ölür. Eklenemezse süreç
/// durdurulur ve <see cref="ProcessContainmentException"/> atılır; köprü süreci kapsanmamışsa hiçbir süreç başlatılmaz.
/// Her koşunun ayrıca kendi işi vardır: koşu nasıl biterse bitsin ağacından kalanlar bitirilmeden dönülmez.
/// </summary>
public sealed class ClaudeCliRunner : IAgentRunner, IDisposable
{
    private const int MaxStderrKept = 4000;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);

    /// <summary>
    /// Koşuyu kullanıcının ayarlarından, eklentilerinden, hook'larından, MCP sunucularından ve komutlarından ayırır;
    /// dosya araçlarını çalışma klasörüne hapseder (`--restricted`). Makinede doğrulandı: `bridge/spike/K2.md`.
    /// </summary>
    public static readonly IReadOnlyList<string> IsolationFlags =
        ["--safe-mode", "--restricted", "--setting-sources", "", "--strict-mcp-config", "--disable-slash-commands"];

    private readonly BridgeOptions _options;
    private readonly ILogger<ClaudeCliRunner> _logger;
    private readonly IProcessJob _job;
    private readonly ChildProcessJob? _ownedJob;
    private readonly bool _explicitJob;
    private readonly Func<IRunJob> _newRunJob = () => new ChildProcessJob();

    public ClaudeCliRunner(BridgeOptions options, ILogger<ClaudeCliRunner> logger)
    {
        _options = options;
        _logger = logger;
        _ownedJob = new ChildProcessJob();
        _job = _ownedJob;
    }

    /// <summary>
    /// Testler için: süreçler verilen işe eklenir, köprünün kendi kapsaması aranmaz. <paramref name="newRunJob"/> verilirse koşu işini o açar.
    /// </summary>
    internal ClaudeCliRunner(BridgeOptions options, ILogger<ClaudeCliRunner> logger, IProcessJob job, Func<IRunJob>? newRunJob = null)
    {
        _options = options;
        _logger = logger;
        _job = job;
        _explicitJob = true;
        _newRunJob = newRunJob ?? _newRunJob;
    }

    public string LastStderr { get; private set; } = "";

    public void Dispose() => _ownedJob?.Dispose();

    public async Task<int> RunAsync(AgentRunSpec spec, Func<string, Task> onStdoutLine, CancellationToken ct)
    {
        LastStderr = "";
        ProcessContainment.EnsureCanStart(_explicitJob);
        var psi = new ProcessStartInfo(ResolveExecutable(_options.ClaudePath, Environment.GetEnvironmentVariable("PATH")))
        {
            WorkingDirectory = spec.WorkingDirectory,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardInputEncoding = Utf8NoBom,
            StandardOutputEncoding = Utf8NoBom,
            StandardErrorEncoding = Utf8NoBom,
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        foreach (var arg in BuildArguments(spec))
        {
            psi.ArgumentList.Add(arg);
        }
        ChildEnvironment.Apply(psi.Environment, ChildEnvironment.Current());

        using var timeout = new CancellationTokenSource(spec.Timeout);
        using var linked = CancellationTokenSource.CreateLinkedTokenSource(ct, timeout.Token);
        using var runJob = _newRunJob();
        using var process = new Process { StartInfo = psi };
        process.Start();
        ProcessContainment.Attach(_job, process, _logger);
        ProcessContainment.Attach(runJob, process, _logger);
        _logger.LogInformation("claude başladı (pid {Pid}) {Dir}", process.Id, spec.WorkingDirectory);
        var stderrTask = ReadCappedAsync(process.StandardError);
        try
        {
            await process.StandardInput.WriteAsync(spec.Prompt.AsMemory(), linked.Token);
            process.StandardInput.Close();
            while (await process.StandardOutput.ReadLineAsync(linked.Token) is { } line)
            {
                await onStdoutLine(line);
            }
            await process.WaitForExitAsync(linked.Token);
        }
        catch (OperationCanceledException)
        {
            Kill(process);
            if (timeout.IsCancellationRequested && !ct.IsCancellationRequested)
            {
                throw new TimeoutException($"Koşu {spec.Timeout} süresini aştı.");
            }
            throw;
        }
        finally
        {
            try
            {
                await ProcessContainment.EndRunAsync(runJob, _logger);
            }
            finally
            {
                LastStderr = await WaitStderrAsync(stderrTask);
            }
        }
        return process.ExitCode;
    }

    /// <summary>Sabit komut satırı. `--bare`, `bypassPermissions` ve `--dangerously-skip-permissions` yoktur.</summary>
    public static IReadOnlyList<string> BuildArguments(AgentRunSpec spec)
    {
        List<string> args =
        [
            "-p",
            "--output-format", "stream-json",
            "--verbose",
            "--permission-mode", "dontAsk",
            .. IsolationFlags,
            "--tools", string.Join(',', spec.Tools),
            "--allowedTools", string.Join(',', spec.AllowedTools),
        ];
        if (spec.DisallowedTools.Count > 0)
        {
            args.Add("--disallowedTools");
            args.Add(string.Join(',', spec.DisallowedTools));
        }
        args.Add("--append-system-prompt-file");
        args.Add(spec.SystemPromptFile);
        if (!string.IsNullOrWhiteSpace(spec.Model))
        {
            args.Add("--model");
            args.Add(spec.Model);
        }
        return args;
    }

    /// <summary>
    /// `claude` adını PATH'te `.exe`, sonra `.cmd` olarak arar. npm'in `claude.cmd` sarmalayıcısı bulunursa yanındaki
    /// `node_modules\@anthropic-ai\claude-code\bin\claude.exe` doğrudan kullanılır (cmd.exe tırnaklaması ve ara süreç olmaz).
    /// </summary>
    public static string ResolveExecutable(string configured, string? pathEnv)
    {
        var resolved = configured;
        if (!Path.IsPathRooted(configured) && Path.GetFileName(configured) == configured)
        {
            var names = Path.HasExtension(configured) ? [configured] : new[] { configured + ".exe", configured + ".cmd" };
            var dirs = (pathEnv ?? "").Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
            resolved = names.SelectMany(n => dirs.Select(d => Path.Combine(d, n))).FirstOrDefault(File.Exists) ?? configured;
        }
        if (resolved.EndsWith(".cmd", StringComparison.OrdinalIgnoreCase))
        {
            var dir = Path.GetDirectoryName(Path.GetFullPath(resolved)) ?? "";
            var exe = Path.Combine(dir, "node_modules", "@anthropic-ai", "claude-code", "bin", "claude.exe");
            if (File.Exists(exe))
            {
                return exe;
            }
        }
        return resolved;
    }

    private void Kill(Process process)
    {
        try
        {
            if (!process.HasExited)
            {
                process.Kill(entireProcessTree: true);
            }
        }
        catch (Exception ex) when (ex is InvalidOperationException or System.ComponentModel.Win32Exception)
        {
            _logger.LogWarning(ex, "claude süreci durdurulamadı.");
        }
    }

    private static async Task<string> ReadCappedAsync(StreamReader reader)
    {
        var sb = new StringBuilder();
        var buffer = new char[1024];
        int read;
        while ((read = await reader.ReadAsync(buffer)) > 0)
        {
            if (sb.Length < MaxStderrKept)
            {
                sb.Append(buffer, 0, Math.Min(read, MaxStderrKept - sb.Length));
            }
        }
        return sb.ToString();
    }

    private static async Task<string> WaitStderrAsync(Task<string> stderrTask)
    {
        try
        {
            return await stderrTask.WaitAsync(TimeSpan.FromSeconds(5));
        }
        catch (Exception ex) when (ex is TimeoutException or IOException or ObjectDisposedException)
        {
            return "";
        }
    }
}
