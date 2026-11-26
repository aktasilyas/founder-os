using System.Diagnostics;
using System.Text;
using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Infrastructure;

/// <summary>
/// Makinedeki `git` ile <see cref="IGitClient"/>. Kabuk yok (`ArgumentList`), çıktı UTF-8, `core.quotepath=false`.
/// Satır sonları dönüştürülmez (`core.autocrlf=false`): dosya diskte nasılsa depoya öyle girer, `IsCleanAsync` ve fark
/// makinenin genel `autocrlf` ayarından etkilenmez. Düzenleyici, sayfalayıcı ve parola istemi açılmaz. Depo hook'ları
/// (`core.hooksPath`) ve kimlik bilgisi yardımcısı (`credential.helper`) kapalıdır. Her `git` süreci bir Job Object'e eklenir;
/// eklenemezse süreç durdurulur ve <see cref="ProcessContainmentException"/> atılır.
/// </summary>
public sealed class GitCliClient : IGitClient, IDisposable
{
    public const string BridgeName = "Founder OS";
    public const string BridgeEmail = "kopru@founder-os.local";

    /// <summary>Köprünün commit'leri makinenin `user.name`/`user.email` ayarından bağımsız olarak hep bu kimlikle atılır.</summary>
    private static readonly string[] Identity = ["-c", "user.name=" + BridgeName, "-c", "user.email=" + BridgeEmail];
    private const int MaxErrorLength = 500;
    private static readonly UTF8Encoding Utf8NoBom = new(encoderShouldEmitUTF8Identifier: false);

    private static readonly string[] FixedConfig =
    [
        "-c", "core.quotepath=false",
        "-c", "core.autocrlf=false",
        "-c", "core.safecrlf=false",
        "-c", "core.pager=",
        "-c", "commit.gpgsign=false",
        "-c", "i18n.commitEncoding=utf-8",
        "-c", "i18n.logOutputEncoding=utf-8",
        "-c", "core.hooksPath=" + (OperatingSystem.IsWindows() ? "NUL" : "/dev/null"),
        "-c", "credential.helper=",
    ];

    private readonly IReadOnlyDictionary<string, string>? _environment;
    private readonly IProcessJob _job;
    private readonly ChildProcessJob? _ownedJob;
    private readonly bool _explicitJob;

    public GitCliClient(IReadOnlyDictionary<string, string>? environment = null)
    {
        _environment = environment;
        _ownedJob = new ChildProcessJob();
        _job = _ownedJob;
    }

    /// <summary>Testler için: süreçler verilen işe eklenir, köprünün kendi kapsaması aranmaz.</summary>
    internal GitCliClient(IProcessJob job, IReadOnlyDictionary<string, string>? environment = null)
    {
        _environment = environment;
        _job = job;
        _explicitJob = true;
    }

    public void Dispose() => _ownedJob?.Dispose();

    public Task InitAsync(string dir, CancellationToken ct)
    {
        Directory.CreateDirectory(dir);
        return RunAsync(dir, ["init", "-q", "-b", "main"], ct);
    }

    public async Task<bool> CommitAllAsync(string dir, string message, CancellationToken ct)
    {
        await RunAsync(dir, ["add", "-A"], ct);
        var staged = await RunAsync(dir, ["status", "--porcelain", "--untracked-files=no"], ct);
        if (staged.Length == 0)
        {
            return false;
        }
        await RunAsync(dir, [.. Identity, "commit", "-q", "--no-verify", "-m", message], ct);
        return true;
    }

    public Task CreateBranchAsync(string dir, string name, CancellationToken ct) =>
        RunAsync(dir, ["switch", "-q", "-c", RefArg(name), "main"], ct);

    public Task CheckoutAsync(string dir, string name, CancellationToken ct) =>
        RunAsync(dir, ["switch", "-q", RefArg(name)], ct);

    public Task<string> DiffAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct) =>
        RunAsync(dir, ["diff", "--no-color", "--no-ext-diff", $"{RefArg(baseRef)}...{RefArg(headRef)}", .. PathFilter(excludePath)], ct);

    public async Task<IReadOnlyList<string>> ChangedFilesAsync(string dir, string baseRef, string headRef, string? excludePath, CancellationToken ct)
    {
        var output = await RunAsync(dir,
            ["diff", "--no-color", "--no-ext-diff", "--name-only", $"{RefArg(baseRef)}...{RefArg(headRef)}", .. PathFilter(excludePath)], ct);
        return output.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
    }

    public Task CleanIgnoredAsync(string dir, CancellationToken ct) => RunAsync(dir, ["clean", "-q", "-fdX"], ct);

    public async Task<string?> ReadAtMergeBaseAsync(string dir, string baseRef, string headRef, string path, CancellationToken ct)
    {
        var mergeBase = (await RunAsync(dir, ["merge-base", RefArg(baseRef), RefArg(headRef)], ct)).Trim();
        var spec = $"{mergeBase}:{PathArg(path)}";
        var (exit, _, _) = await ExecAsync(dir, ["cat-file", "-e", spec], ct);
        return exit == 0 ? await RunAsync(dir, ["show", spec], ct) : null;
    }

    /// <summary>Boşsa yalnız `--`; doluysa `-- . :(exclude)&lt;yol&gt;`.</summary>
    private static string[] PathFilter(string? excludePath) =>
        excludePath is null ? ["--"] : ["--", ".", $":(exclude){PathArg(excludePath)}"];

    /// <summary>Seçenek gibi okunabilecek ya da pathspec büyüsü taşıyan yollar reddedilir.</summary>
    private static string PathArg(string path) =>
        string.IsNullOrWhiteSpace(path) || path.StartsWith('-') || path.StartsWith(':') || Path.IsPathRooted(path)
            ? throw new GitException($"Geçersiz yol: {path}")
            : path;

    public async Task MergeNoFfAsync(string dir, string branch, string message, CancellationToken ct)
    {
        try
        {
            await RunAsync(dir, [.. Identity, "merge", "-q", "--no-ff", "--no-edit", "--no-verify", "-m", message, RefArg(branch)], ct);
        }
        catch (GitException)
        {
            if (File.Exists(Path.Combine(dir, ".git", "MERGE_HEAD")))
            {
                await RunAsync(dir, ["merge", "--abort"], CancellationToken.None);
            }
            throw;
        }
    }

    public async Task<string> CurrentBranchAsync(string dir, CancellationToken ct) =>
        (await RunAsync(dir, ["branch", "--show-current"], ct)).Trim();

    public async Task<bool> IsCleanAsync(string dir, CancellationToken ct) =>
        (await RunAsync(dir, ["status", "--porcelain", "--untracked-files=all"], ct)).Length == 0;

    /// <summary>Seçenek gibi okunabilecek dal ve ref adları reddedilir.</summary>
    private static string RefArg(string name) =>
        string.IsNullOrWhiteSpace(name) || name.StartsWith('-')
            ? throw new GitException($"Geçersiz dal ya da ref adı: {name}")
            : name;

    internal async Task<string> RunAsync(string dir, string[] args, CancellationToken ct)
    {
        var (exit, stdout, stderr) = await ExecAsync(dir, args, ct);
        if (exit != 0)
        {
            var message = stderr.Trim();
            if (message.Length == 0)
            {
                message = $"git {args.FirstOrDefault(a => !a.StartsWith('-') && !a.Contains('='))} çıkış kodu {exit}";
            }
            throw new GitException(message.Length > MaxErrorLength ? message[..MaxErrorLength] : message);
        }
        return stdout;
    }

    private async Task<(int Exit, string Stdout, string Stderr)> ExecAsync(string dir, string[] args, CancellationToken ct)
    {
        if (!Directory.Exists(dir))
        {
            throw new GitException($"Klasör bulunamadı: {dir}");
        }
        ProcessContainment.EnsureCanStart(_explicitJob);
        var psi = new ProcessStartInfo("git")
        {
            WorkingDirectory = dir,
            RedirectStandardInput = true,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            StandardOutputEncoding = Utf8NoBom,
            StandardErrorEncoding = Utf8NoBom,
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        foreach (var arg in FixedConfig.Concat(args))
        {
            psi.ArgumentList.Add(arg);
        }
        PrepareEnvironment(psi.Environment);

        using var process = new Process { StartInfo = psi };
        try
        {
            process.Start();
        }
        catch (System.ComponentModel.Win32Exception ex)
        {
            throw new GitException($"git başlatılamadı: {ex.Message}");
        }
        ProcessContainment.Attach(_job, process);
        process.StandardInput.Close();
        var stdoutTask = process.StandardOutput.ReadToEndAsync(ct);
        var stderrTask = process.StandardError.ReadToEndAsync(ct);
        try
        {
            await process.WaitForExitAsync(ct);
            return (process.ExitCode, await stdoutTask, await stderrTask);
        }
        catch (OperationCanceledException)
        {
            try
            {
                process.Kill(entireProcessTree: true);
            }
            catch (InvalidOperationException)
            {
            }
            throw;
        }
    }

    /// <summary>
    /// Ortam izin listesinden kurulur (üst sürecin `GIT_*` değişkenleri de geçmez); istem, düzenleyici ve sayfalayıcı kapatılır.
    /// </summary>
    private void PrepareEnvironment(IDictionary<string, string?> env)
    {
        var extra = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["GIT_TERMINAL_PROMPT"] = "0",
            ["GIT_EDITOR"] = "true",
            ["GIT_SEQUENCE_EDITOR"] = "true",
            ["GIT_PAGER"] = "",
            ["GIT_ASKPASS"] = "",
            ["GCM_INTERACTIVE"] = "never",
        };
        if (_environment is not null)
        {
            foreach (var (key, value) in _environment)
            {
                extra[key] = value;
            }
        }
        ChildEnvironment.Apply(env, ChildEnvironment.Current(), extra);
    }
}
