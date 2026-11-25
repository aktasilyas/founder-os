using System.Text;
using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Bir doğrulama komutunun sonucu. <see cref="Tail"/>: çıktının son 40 satırı. Süre dolduysa çıkış kodu -1.
/// <see cref="Skipped"/>: <c>flutter test</c> çıktısındaki kapatılmış (atlanan) test sayısı; diğer komutlarda 0.
/// </summary>
public sealed record VerifyStep(string Command, int ExitCode, string Tail, int Skipped = 0)
{
    /// <summary>Çıkış 0 ve kapatılmış test yok.</summary>
    public bool Passed => ExitCode == 0 && Skipped == 0;
}

/// <summary>
/// <see cref="Ran"/> false ise doğrulama komutu tanımlı değildi (proje kökünde <c>pubspec.yaml</c> yok).
/// <see cref="SkippedTests"/> &gt; 0 ise rapor başarısızdır: kapatılmış test geçmiş sayılmaz.
/// </summary>
public sealed record VerifyReport(bool Ran, bool Passed, IReadOnlyList<VerifyStep> Steps)
{
    public int SkippedTests => Steps.Sum(s => s.Skipped);

    public string ToMarkdown()
    {
        var sb = new StringBuilder("# Doğrulama\n\n");
        if (!Ran)
        {
            return sb.Append(Verifier.NotDefinedMessage).Append('\n').ToString();
        }
        sb.Append(Passed ? "Sonuç: geçti.\n" : "Sonuç: başarısız.\n");
        if (SkippedTests > 0)
        {
            sb.Append("Kapatılmış test: ").Append(SkippedTests).Append(".\n");
        }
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
public sealed partial class Verifier(ICommandRunner runner)
{
    public const string NotDefinedMessage = "Doğrulama komutu tanımlı değil; testler koşulmadı.";
    public const string TestCommand = "flutter test";
    public const int TailLines = 40;
    public static readonly TimeSpan StepTimeout = TimeSpan.FromMinutes(10);

    public static readonly IReadOnlyList<(string File, string[] Args)> Commands =
    [
        ("flutter", ["pub", "get"]),
        ("flutter", ["analyze"]),
        ("flutter", ["test"]),
    ];

    /// <summary>`flutter test` özet satırı: <c>00:02 +5 ~1 -2: …</c>; <c>~n</c> kapatılmış test sayısıdır (bridge/spike/K5.md, Adım 4).</summary>
    [GeneratedRegex(@"^\d+:\d+ \+\d+(?: ~(\d+))?(?: -\d+)?:")]
    private static partial Regex SummaryRegex();

    /// <summary><paramref name="onStep"/>: her adım bittiğinde (sırayla) çağrılır; olaylar adım bittikçe yayınlansın diye.</summary>
    public async Task<VerifyReport> RunAsync(string workDir, CancellationToken ct, Func<VerifyStep, Task>? onStep = null)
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
            var skipped = command == TestCommand && result.ExitCode == 0 ? SkippedCount(result.Output) : 0;
            var step = new VerifyStep(command, result.ExitCode, Tail(result.Output), skipped);
            steps.Add(step);
            if (onStep is not null)
            {
                await onStep(step);
            }
            if (!step.Passed)
            {
                return new VerifyReport(true, false, steps);
            }
        }
        return new VerifyReport(true, true, steps);
    }

    /// <summary>"geçti", "başarısız (çıkış N)" ya da "başarısız (kapatılmış test: N)".</summary>
    public static string Describe(VerifyStep step) => step switch
    {
        { ExitCode: not 0 } => $"başarısız (çıkış {step.ExitCode})",
        { Skipped: > 0 } => $"başarısız (kapatılmış test: {step.Skipped})",
        _ => "geçti",
    };

    /// <summary>Çıktının son dolu satırı `flutter test` özetiyse içindeki <c>~n</c>; yoksa 0.</summary>
    public static int SkippedCount(string output)
    {
        var last = output.Replace("\r\n", "\n").Split('\n').LastOrDefault(l => l.Trim().Length > 0)?.Trim();
        var match = last is null ? Match.Empty : SummaryRegex().Match(last);
        return match.Success && match.Groups[1].Success ? int.Parse(match.Groups[1].Value, System.Globalization.CultureInfo.InvariantCulture) : 0;
    }

    /// <summary>Çıktının son <see cref="TailLines"/> satırı (satır sonları <c>\n</c>).</summary>
    public static string Tail(string output)
    {
        var lines = output.Replace("\r\n", "\n").TrimEnd('\n').Split('\n');
        return string.Join('\n', lines.Length > TailLines ? lines[^TailLines..] : lines);
    }
}
