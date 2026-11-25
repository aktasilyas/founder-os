using System.Text;

namespace FounderOs.Bridge.Application;

/// <summary>Bir doğrulama komutunun sonucu. <see cref="Tail"/>: çıktının son 40 satırı. Süre dolduysa çıkış kodu -1.</summary>
public sealed record VerifyStep(string Command, int ExitCode, string Tail);

/// <summary><see cref="Ran"/> false ise doğrulama komutu tanımlı değildi (proje kökünde <c>pubspec.yaml</c> yok).</summary>
public sealed record VerifyReport(bool Ran, bool Passed, IReadOnlyList<VerifyStep> Steps)
{
    public string ToMarkdown()
    {
        var sb = new StringBuilder("# Doğrulama\n\n");
        if (!Ran)
        {
            return sb.Append(Verifier.NotDefinedMessage).Append('\n').ToString();
        }
        sb.Append(Passed ? "Sonuç: geçti.\n" : "Sonuç: başarısız.\n");
        foreach (var step in Steps)
        {
            sb.Append("\n## `").Append(step.Command).Append("`: ").Append(Verifier.Describe(step)).Append("\n\n```text\n")
                .Append(step.Tail.TrimEnd()).Append("\n```\n");
        }
        return sb.ToString();
    }
}

/// <summary>
/// Proje klasöründe sabit doğrulama komutlarını sırayla koşar; biri başarısız olursa sonrakiler koşmaz.
/// Komutlar yalnız proje kökünde <c>pubspec.yaml</c> varsa koşar.
/// </summary>
public sealed class Verifier(ICommandRunner runner)
{
    public const string NotDefinedMessage = "Doğrulama komutu tanımlı değil; testler koşulmadı.";
    public const int TailLines = 40;
    public static readonly TimeSpan StepTimeout = TimeSpan.FromMinutes(10);

    public static readonly IReadOnlyList<(string File, string[] Args)> Commands =
    [
        ("flutter", ["pub", "get"]),
        ("flutter", ["analyze"]),
        ("flutter", ["test"]),
    ];

    public async Task<VerifyReport> RunAsync(string workDir, CancellationToken ct)
    {
        if (!File.Exists(Path.Combine(workDir, "pubspec.yaml")))
        {
            return new VerifyReport(false, false, []);
        }
        var steps = new List<VerifyStep>();
        foreach (var (file, args) in Commands)
        {
            var command = string.Join(' ', [file, .. args]);
            CommandResult result;
            try
            {
                result = await runner.RunAsync(workDir, file, args, StepTimeout, ct);
            }
            catch (TimeoutException)
            {
                result = new CommandResult(-1, $"Komut {StepTimeout.TotalMinutes:0} dakikayı aştı ve durduruldu.");
            }
            steps.Add(new VerifyStep(command, result.ExitCode, Tail(result.Output)));
            if (result.ExitCode != 0)
            {
                return new VerifyReport(true, false, steps);
            }
        }
        return new VerifyReport(true, true, steps);
    }

    /// <summary>"geçti" ya da "başarısız (çıkış N)".</summary>
    public static string Describe(VerifyStep step) => step.ExitCode == 0 ? "geçti" : $"başarısız (çıkış {step.ExitCode})";

    /// <summary>Çıktının son <see cref="TailLines"/> satırı (satır sonları <c>\n</c>).</summary>
    public static string Tail(string output)
    {
        var lines = output.Replace("\r\n", "\n").TrimEnd('\n').Split('\n');
        return string.Join('\n', lines.Length > TailLines ? lines[^TailLines..] : lines);
    }
}
