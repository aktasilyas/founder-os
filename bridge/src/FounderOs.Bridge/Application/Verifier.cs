using System.Text;
using System.Text.RegularExpressions;

namespace FounderOs.Bridge.Application;

/// <summary>`flutter test` nihai özetinin sorunu; <see cref="None"/> dışındaki her değer adımı düşürür (F0-5).</summary>
public enum TestSummaryProblem
{
    /// <summary>Son dolu satır olumlu nihai özet (<c>All tests passed!</c>).</summary>
    None,

    /// <summary>Son dolu satır nihai özet değil (özet yok ya da yalnız ara ilerleme satırı).</summary>
    Missing,

    /// <summary>Özet biçiminde ama sayılar okunamıyor ya da taşıyor.</summary>
    Malformed,

    /// <summary>Özet <c>+0</c>: hiç test koşmadı.</summary>
    NoTests,

    /// <summary>Özette <c>-n</c> &gt; 0: başarısız test var.</summary>
    Failures,
}

/// <summary>`flutter test` nihai özetinden okunanlar; <see cref="Ran"/> yalnız özet okunabildiyse doludur.</summary>
public sealed record TestSummary(TestSummaryProblem Problem, int? Ran, int Skipped, int Failed);

/// <summary>
/// Bir doğrulama komutunun sonucu. <see cref="Tail"/>: çıktının son 40 satırı. Süre dolduysa çıkış kodu -1.
/// <see cref="Skipped"/>: <c>flutter test</c> çıktısındaki kapatılmış (atlanan) test sayısı; diğer komutlarda 0.
/// <see cref="TestsRan"/>: <c>flutter test</c> nihai özetindeki koşan test sayısı (<c>+n</c>); okunamadıysa ya da başka komutsa null.
/// <see cref="Problem"/>: çıkış 0 ile biten <c>flutter test</c> adımında nihai özetin sorunu; diğer adımlarda <see cref="TestSummaryProblem.None"/>.
/// </summary>
public sealed record VerifyStep(
    string Command,
    int ExitCode,
    string Tail,
    int Skipped = 0,
    int? TestsRan = null,
    TestSummaryProblem Problem = TestSummaryProblem.None,
    int FailedTests = 0)
{
    /// <summary>Çıkış 0, kapatılmış test yok ve (test adımıysa) olumlu nihai özet var.</summary>
    public bool Passed => ExitCode == 0 && Skipped == 0 && Problem == TestSummaryProblem.None;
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
        ("flutter", ["build", "apk", "--debug"]),
    ];

    /// <summary>`flutter test` başarı kapanışı (bridge/spike/K5.md, Adım 4: <c>00:00 +2 ~1: All tests passed!</c>).</summary>
    public const string PassedClosing = "All tests passed!";

    /// <summary>`flutter test` özet satırı: <c>00:02 +5 ~1 -2: …</c>; <c>~n</c> kapatılmış test sayısıdır (bridge/spike/K5.md, Adım 4).</summary>
    [GeneratedRegex(@"^\d+:\d+ \+\d+(?: ~(\d+))?(?: -\d+)?:")]
    private static partial Regex SummaryRegex();

    /// <summary>Özet biçimine giren her satır: zaman ve <c>+</c> ile başlar.</summary>
    [GeneratedRegex(@"^\d+:\d+ \+")]
    private static partial Regex SummaryPrefixRegex();

    /// <summary>Tam özet satırı: <c>+n</c>, isteğe bağlı <c>~n</c> ve <c>-n</c>, ardından metin.</summary>
    [GeneratedRegex(@"^\d+:\d+ \+(\d+)(?: ~(\d+))?(?: -(\d+))?: (.*)$")]
    private static partial Regex FullSummaryRegex();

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
            var step = new VerifyStep(command, result.ExitCode, Tail(result.Output));
            if (command == TestCommand && result.ExitCode == 0)
            {
                // Çıkış 0 tek başına yetmez: hiç test koşmayan ya da özeti okunamayan koşu geçmiş sayılmaz (F0-5).
                var summary = ReadSummary(result.Output);
                step = step with { Skipped = summary.Skipped, TestsRan = summary.Ran, Problem = summary.Problem, FailedTests = summary.Failed };
            }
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

    /// <summary>"geçti", "başarısız (çıkış N)", "başarısız (kapatılmış test: N)" ya da nihai özetin sorunu.</summary>
    public static string Describe(VerifyStep step) => step switch
    {
        { ExitCode: not 0 } => $"başarısız (çıkış {step.ExitCode})",
        { Problem: TestSummaryProblem.Missing } => "başarısız (test özeti yok)",
        { Problem: TestSummaryProblem.Malformed } => "başarısız (test özeti okunamadı)",
        { Problem: TestSummaryProblem.Failures } => $"başarısız (başarısız test: {step.FailedTests})",
        { Skipped: > 0 } => $"başarısız (kapatılmış test: {step.Skipped})",
        { Problem: TestSummaryProblem.NoTests } => "başarısız (hiç test koşmadı)",
        _ => "geçti",
    };

    /// <summary>
    /// Yalnız <b>nihai özet</b> geçerlidir: çıktının son dolu satırı. Özet biçiminde değilse ya da başarı kapanışını
    /// (<see cref="PassedClosing"/>) taşımıyorsa (ara ilerleme satırı) <see cref="TestSummaryProblem.Missing"/>; biçimdeyken sayılar
    /// okunamıyor ya da <see cref="int"/>'e sığmıyorsa <see cref="TestSummaryProblem.Malformed"/>; <c>-n</c> &gt; 0 ise
    /// <see cref="TestSummaryProblem.Failures"/>; <c>+0</c> ise <see cref="TestSummaryProblem.NoTests"/>. <c>~n</c> ayrıca
    /// <see cref="TestSummary.Skipped"/>'e yazılır. Sınır: tek testin koştuğu koşu da geçer; tabana göre azalma burada görülmez.
    /// </summary>
    public static TestSummary ReadSummary(string output)
    {
        var last = LastLine(output);
        if (last is null || !SummaryPrefixRegex().IsMatch(last))
        {
            return new TestSummary(TestSummaryProblem.Missing, null, 0, 0);
        }
        var match = FullSummaryRegex().Match(last);
        if (!match.Success
            || !TryCount(match.Groups[1], out var ran)
            || !TryCount(match.Groups[2], out var skipped)
            || !TryCount(match.Groups[3], out var failed))
        {
            return new TestSummary(TestSummaryProblem.Malformed, null, 0, 0);
        }
        var problem = failed > 0 ? TestSummaryProblem.Failures
            : match.Groups[4].Value != PassedClosing ? TestSummaryProblem.Missing
            : ran == 0 ? TestSummaryProblem.NoTests
            : TestSummaryProblem.None;
        return new TestSummary(problem, problem == TestSummaryProblem.Missing ? null : ran, skipped, failed);
    }

    /// <summary>Grup yoksa 0; varsa <see cref="int"/>'e sığmalı.</summary>
    private static bool TryCount(Group group, out int value)
    {
        value = 0;
        return !group.Success
            || int.TryParse(group.Value, System.Globalization.NumberStyles.None, System.Globalization.CultureInfo.InvariantCulture, out value);
    }

    private static string? LastLine(string output) =>
        output.Replace("\r\n", "\n").Split('\n').LastOrDefault(l => l.Trim().Length > 0)?.Trim();

    /// <summary>Çıktının son dolu satırı `flutter test` özetiyse içindeki <c>~n</c>; yoksa 0.</summary>
    public static int SkippedCount(string output)
    {
        var last = LastLine(output);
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
