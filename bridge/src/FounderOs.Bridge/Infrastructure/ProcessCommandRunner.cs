using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Komutu kabuksuz başlatır; stdout ve stderr birleşik toplanır (en çok 1 MB, sonu tutulur). Süreç köprüyle yaşayan
/// <see cref="ChildProcessJob"/>'a eklenir; eklenemezse süreç durdurulur ve <see cref="ProcessContainmentException"/> atılır.
/// Köprü süreci kapsanmamışsa (<see cref="ChildProcessJob.IsContained"/>) hiçbir süreç başlatılmaz.
/// Her koşunun ayrıca kendi işi vardır: koşu nasıl biterse bitsin ağacından kalanlar bitirilmeden dönülmez.
/// Ad PATH'te `.exe`, `.bat`, `.cmd` sırasıyla aranır (Windows'ta `flutter.bat`).
/// </summary>
public sealed class ProcessCommandRunner : ICommandRunner, IDisposable
{
    private const int MaxOutput = 1_000_000;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);
    private readonly ILogger<ProcessCommandRunner> _logger;
    private readonly IProcessJob _job;
    private readonly ChildProcessJob? _ownedJob;
    private readonly bool _explicitJob;
    private readonly Func<IRunJob> _newRunJob = () => new ChildProcessJob();

    public ProcessCommandRunner(ILogger<ProcessCommandRunner> logger)
    {
        _logger = logger;
        _ownedJob = new ChildProcessJob();
        _job = _ownedJob;
    }

    /// <summary>
    /// Testler için: süreçler verilen işe eklenir, köprünün kendi kapsaması aranmaz. <paramref name="newRunJob"/> verilirse koşu işini o açar.
    /// </summary>
    internal ProcessCommandRunner(ILogger<ProcessCommandRunner> logger, IProcessJob job, Func<IRunJob>? newRunJob = null)
    {
        _logger = logger;
        _job = job;
        _explicitJob = true;
        _newRunJob = newRunJob ?? _newRunJob;
    }

    public void Dispose() => _ownedJob?.Dispose();

    public async Task<CommandResult> RunAsync(string workDir, string file, IReadOnlyList<string> args, TimeSpan timeout, CancellationToken ct)
    {
        ProcessContainment.EnsureCanStart(_explicitJob);
        var psi = new ProcessStartInfo(ResolveExecutable(file, Environment.GetEnvironmentVariable("PATH")))
        {
            WorkingDirectory = workDir,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardOutputEncoding = Utf8NoBom,
            StandardErrorEncoding = Utf8NoBom,
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        foreach (var arg in args)
        {
            psi.ArgumentList.Add(arg);
        }
        ChildEnvironment.Apply(psi.Environment, ChildEnvironment.Current());

        using var timer = new CancellationTokenSource(timeout);
        using var linked = CancellationTokenSource.CreateLinkedTokenSource(ct, timer.Token);
        using var runJob = _newRunJob();
        using var process = new Process { StartInfo = psi };
        var output = new StringBuilder();
        void Append(string? line)
        {
            if (line is null)
            {
                return;
            }
            lock (output)
            {
                output.Append(line).Append('\n');
                if (output.Length > MaxOutput)
                {
                    output.Remove(0, output.Length - MaxOutput);
                }
            }
        }
        process.OutputDataReceived += (_, e) => Append(e.Data);
        process.ErrorDataReceived += (_, e) => Append(e.Data);
        process.Start();
        ProcessContainment.Attach(_job, process, _logger);
        ProcessContainment.Attach(runJob, process, _logger);
        try
        {
            process.StandardInput.Close();
            process.BeginOutputReadLine();
            process.BeginErrorReadLine();
            await process.WaitForExitAsync(linked.Token);
        }
        catch (OperationCanceledException)
        {
            Kill(process);
            if (timer.IsCancellationRequested && !ct.IsCancellationRequested)
            {
                throw new TimeoutException($"Komut {timeout} süresini aştı.");
            }
            throw;
        }
        finally
        {
            await ProcessContainment.EndRunAsync(runJob, _logger);
        }
        lock (output)
        {
            return new CommandResult(process.ExitCode, output.ToString());
        }
    }

    /// <summary>Kök yol ya da uzantılı ad olduğu gibi döner; değilse PATH'te `.exe`, `.bat`, `.cmd` sırasıyla aranır.</summary>
    public static string ResolveExecutable(string name, string? pathEnv)
    {
        if (Path.IsPathRooted(name) || Path.GetFileName(name) != name || Path.HasExtension(name))
        {
            return name;
        }
        var dirs = (pathEnv ?? "").Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        return new[] { ".exe", ".bat", ".cmd" }
            .SelectMany(ext => dirs.Select(d => Path.Combine(d, name + ext)))
            .FirstOrDefault(File.Exists) ?? name;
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
            _logger.LogWarning(ex, "Süreç durdurulamadı.");
        }
    }
}
