using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class VerifierTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "verify-" + Guid.NewGuid().ToString("N"));
    private readonly FakeCommandRunner _commands = new();

    public VerifierTests()
    {
        Directory.CreateDirectory(_dir);
        File.WriteAllText(Path.Combine(_dir, "pubspec.yaml"), "name: deneme\n");
    }

    public void Dispose() => TempDir.ForceDelete(_dir);

    private Task<VerifyReport> Run() => new Verifier(_commands).RunAsync(_dir, Ct);

    [Fact]
    public async Task All_four_pass_in_order()
    {
        var report = await Run();

        Assert.True(report.Ran);
        Assert.True(report.Passed);
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test", "flutter build apk --debug"], report.Steps.Select(s => s.Command));
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test", "flutter build apk --debug"], _commands.Calls);
        Assert.All(report.Steps, s => Assert.Equal(0, s.ExitCode));
    }

    [Fact]
    public async Task Failed_build_fails_verification_and_appears_in_the_report()
    {
        _commands.Handler = (_, command) => command switch
        {
            "flutter test" => new CommandResult(0, FakeCommandRunner.PassingTestOutput),
            "flutter build apk --debug" => new CommandResult(1, "Gradle derlemesi başarısız."),
            _ => new CommandResult(0, ""),
        };

        var report = await Run();

        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(4, report.Steps.Count);
        Assert.True(report.Steps[2].Passed);
        Assert.Equal("flutter build apk --debug", report.Steps[^1].Command);
        Assert.Equal(1, report.Steps[^1].ExitCode);
        var markdown = report.ToMarkdown();
        Assert.Contains("## `flutter build apk --debug`: başarısız (çıkış 1)", markdown);
        Assert.Contains("Gradle derlemesi başarısız.", markdown);
    }

    [Fact]
    public async Task Build_timeout_is_exit_minus_one_and_fails()
    {
        _commands.Handler = (_, command) => command switch
        {
            "flutter test" => new CommandResult(0, FakeCommandRunner.PassingTestOutput),
            "flutter build apk --debug" => throw new TimeoutException(),
            _ => new CommandResult(0, ""),
        };

        var report = await Run();

        Assert.False(report.Passed);
        Assert.Equal(4, report.Steps.Count);
        var step = report.Steps[^1];
        Assert.Equal("flutter build apk --debug", step.Command);
        Assert.Equal(-1, step.ExitCode);
        Assert.Contains("10 dakikayı aştı", step.Tail);
    }

    [Fact]
    public async Task Failed_analyze_stops_before_test()
    {
        _commands.Handler = (_, c) => new CommandResult(c == "flutter analyze" ? 1 : 0, "info - x");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(2, report.Steps.Count);
        Assert.Equal(1, report.Steps[^1].ExitCode);
        Assert.DoesNotContain("flutter test", _commands.Calls);
        Assert.Contains("başarısız (çıkış 1)", report.ToMarkdown());
    }

    [Fact]
    public async Task Without_pubspec_nothing_runs()
    {
        File.Delete(Path.Combine(_dir, "pubspec.yaml"));

        var report = await Run();

        Assert.False(report.Ran);
        Assert.False(report.Passed);
        Assert.Empty(report.Steps);
        Assert.Empty(_commands.Calls);
        Assert.Contains(Verifier.NotDefinedMessage, report.ToMarkdown());
    }

    [Fact]
    public async Task Timeout_is_exit_minus_one_and_fails()
    {
        _commands.Handler = (_, c) => c == "flutter pub get" ? throw new TimeoutException() : new CommandResult(0, "");

        var report = await Run();

        Assert.False(report.Passed);
        var step = Assert.Single(report.Steps);
        Assert.Equal(-1, step.ExitCode);
        Assert.Contains("10 dakikayı aştı", step.Tail);
    }

    [Fact]
    public async Task Tail_keeps_last_40_lines()
    {
        var output = string.Join("\r\n", Enumerable.Range(1, 100).Select(i => $"satır {i}")) + "\r\n";
        _commands.Handler = (_, _) => new CommandResult(0, output);

        var report = await Run();

        var lines = report.Steps[0].Tail.Split('\n');
        Assert.Equal(40, lines.Length);
        Assert.Equal("satır 61", lines[0]);
        Assert.Equal("satır 100", lines[^1]);
    }

    [Fact]
    public async Task On_step_is_called_after_each_step_in_order()
    {
        var seen = new List<string>();
        _commands.Handler = (_, c) =>
        {
            seen.Add("koşu " + c);
            return new CommandResult(0, c == "flutter test" ? FakeCommandRunner.PassingTestOutput : "");
        };

        await new Verifier(_commands).RunAsync(_dir, Ct, step =>
        {
            seen.Add("bitti " + step.Command);
            return Task.CompletedTask;
        });

        Assert.Equal(
            [
                "koşu flutter pub get", "bitti flutter pub get",
                "koşu flutter analyze", "bitti flutter analyze",
                "koşu flutter test", "bitti flutter test",
                "koşu flutter build apk --debug", "bitti flutter build apk --debug",
            ],
            seen);
    }

    [Fact]
    public async Task Skipped_tests_are_counted_and_fail_the_report()
    {
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:01 +4: a\n00:02 +5 ~1: All tests passed!\n\n" : "");

        var report = await Run();

        Assert.Equal(1, report.SkippedTests);
        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(3, report.Steps.Count);
        Assert.Contains("Kapatılmış test: 1", report.ToMarkdown());
    }

    [Theory]
    [InlineData("00:00 +2 ~1: All tests passed!", 1)]
    [InlineData("00:03 +12 ~3 -1: Some tests failed.", 3)]
    [InlineData("00:02 +5: All tests passed!", 0)]
    [InlineData("", 0)]
    public void Skipped_count_comes_from_the_last_non_empty_line(string last, int expected)
    {
        Assert.Equal(expected, Verifier.SkippedCount("00:00 +0: başlangıç\n" + last + "\n\n"));
        Assert.Equal(0, Verifier.SkippedCount("00:00 +0 ~9: ara satır\n00:01 +1: All tests passed!\n"));
    }

    [Fact]
    public async Task No_skipped_tests_passes_with_zero()
    {
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:02 +5: All tests passed!\n" : "");

        var report = await Run();

        Assert.Equal(0, report.SkippedTests);
        Assert.True(report.Passed);
        Assert.DoesNotContain("Kapatılmış test", report.ToMarkdown());
    }

    [Fact]
    public async Task Cancellation_propagates()
    {
        using var cts = new CancellationTokenSource();
        _commands.Hold = new TaskCompletionSource().Task;
        var run = new Verifier(_commands).RunAsync(_dir, cts.Token);

        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => run);
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public async Task F0_5_kapali_zero_tests_fails()
    {
        // P-F: hiç test koşmadıysa (+0) doğrulama geçmez.
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:00 +0: All tests passed!\n" : "");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(0, report.SkippedTests);
        Assert.Equal(TestSummaryProblem.NoTests, report.Steps[^1].Problem);
        Assert.Contains("başarısız (hiç test koşmadı)", report.ToMarkdown());
    }

    [Fact]
    [Trait("F0-5", "acik")]
    public async Task F0_5_bugun_single_test_passes()
    {
        // F0-5 kapısı gelince: test sayısı tabana göre azaldıysa geçmemeli; bugün taban sayısı tutulmuyor.
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:01 +1: All tests passed!\n" : "");

        var report = await Run();

        Assert.True(report.Passed);
        Assert.Equal(0, report.SkippedTests);
    }

    [Fact]
    [Trait("F0-5", "kapali")]
    public async Task F0_5_kapali_no_summary_line_with_exit_zero_fails()
    {
        // P-F: özet satırı yoksa (test koşmadı) doğrulama geçmez.
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "No tests ran.\n" : "");

        var report = await Run();

        Assert.False(report.Passed);
        Assert.Equal(0, report.SkippedTests);
        Assert.Equal(TestSummaryProblem.Missing, report.Steps[^1].Problem);
        Assert.Contains("başarısız (test özeti yok)", report.ToMarkdown());
        Assert.DoesNotContain("Kapatılmış test", report.ToMarkdown());
    }

    [Theory]
    [InlineData("00:02 +3: All tests passed!", TestSummaryProblem.None, 3)]
    [InlineData("00:00 +2 ~1: All tests passed!", TestSummaryProblem.None, 2)]
    [InlineData("00:00 +0: All tests passed!", TestSummaryProblem.NoTests, 0)]
    [InlineData("", TestSummaryProblem.Missing, null)]
    [InlineData("No tests ran.", TestSummaryProblem.Missing, null)]
    [InlineData("00:01 +4: sayac artar", TestSummaryProblem.Missing, null)]
    [InlineData("00:02 +x: All tests passed!", TestSummaryProblem.Malformed, null)]
    [InlineData("00:02 +3 -: All tests passed!", TestSummaryProblem.Malformed, null)]
    [InlineData("00:02 +99999999999: All tests passed!", TestSummaryProblem.Malformed, null)]
    [InlineData("00:02 +3 ~99999999999: All tests passed!", TestSummaryProblem.Malformed, null)]
    [InlineData("00:02 +3 -1: All tests passed!", TestSummaryProblem.Failures, 3)]
    [InlineData("00:02 +3 -1: Some tests failed.", TestSummaryProblem.Failures, 3)]
    public void Final_summary_is_read_from_the_last_non_empty_line(string last, TestSummaryProblem problem, int? ran)
    {
        var summary = Verifier.ReadSummary("00:00 +0: başlangıç\n00:01 +1: bir\n" + last + "\n\n");

        Assert.Equal(problem, summary.Problem);
        Assert.Equal(ran, summary.Ran);
    }

    [Theory]
    [InlineData("00:02 +3: All tests passed!\n", true, "geçti")]
    [InlineData("00:02 +3 ~1: All tests passed!\n", false, "başarısız (kapatılmış test: 1)")]
    [InlineData("00:00 +0: All tests passed!\n", false, "başarısız (hiç test koşmadı)")]
    [InlineData("", false, "başarısız (test özeti yok)")]
    [InlineData("00:00 +0: a\n00:01 +1: b\n", false, "başarısız (test özeti yok)")]
    [InlineData("00:02 +x: All tests passed!\n", false, "başarısız (test özeti okunamadı)")]
    [InlineData("00:02 +2147483648: All tests passed!\n", false, "başarısız (test özeti okunamadı)")]
    [InlineData("00:02 +3 -1: All tests passed!\n", false, "başarısız (başarısız test: 1)")]
    public async Task Test_step_with_exit_zero_passes_only_on_a_positive_final_summary(string output, bool passed, string described)
    {
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? output : "");

        var report = await Run();

        Assert.Equal(passed, report.Passed);
        Assert.Equal(passed ? 4 : 3, report.Steps.Count);
        Assert.Equal(described, Verifier.Describe(report.Steps[2]));
    }

    [Fact]
    public async Task Test_step_with_exit_one_still_fails_on_exit_code()
    {
        _commands.Handler = (_, c) => new CommandResult(c == "flutter test" ? 1 : 0, c == "flutter test" ? "00:02 +3: All tests passed!\n" : "");

        var report = await Run();

        Assert.False(report.Passed);
        Assert.DoesNotContain("flutter build apk --debug", _commands.Calls);
        Assert.Equal("başarısız (çıkış 1)", Verifier.Describe(report.Steps[^1]));
    }

    [Fact]
    public async Task Positive_summary_counts_the_tests_that_ran()
    {
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:01 +2: a\n00:02 +3: All tests passed!\n" : "");

        var report = await Run();

        Assert.True(report.Passed);
        Assert.Equal(3, report.Steps[2].TestsRan);
        Assert.Null(report.Steps[0].TestsRan);
        Assert.Null(report.Steps[^1].TestsRan);
    }

    [Fact]
    public async Task Final_summary_with_crlf_and_trailing_blank_lines_runs_apk_once()
    {
        const string output = "00:01 +2: ilerleme\r\n00:02 +3: All tests passed!\r\n\r\n \r\n";
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? output : "");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.True(report.Passed);
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test", "flutter build apk --debug"], _commands.Calls);
        Assert.Equal(_commands.Calls, report.Steps.Select(s => s.Command));
        Assert.All(report.Steps, s => Assert.True(s.Passed));

        var testStep = report.Steps[2];
        Assert.Equal(TestSummaryProblem.None, testStep.Problem);
        Assert.Equal(3, testStep.TestsRan);
    }

    [Theory]
    [InlineData("Warning: Flutter test output incomplete.")]
    [InlineData("00:03 +3: ilerleme")]
    public async Task Non_summary_line_after_positive_summary_stops_before_apk(string lastLine)
    {
        var output = $"00:01 +2: ilerleme\n00:02 +3: All tests passed!\n{lastLine}\n";
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? output : "");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test"], _commands.Calls);
        Assert.Equal(_commands.Calls, report.Steps.Select(s => s.Command));

        var testStep = report.Steps[^1];
        Assert.Equal(0, testStep.ExitCode);
        Assert.False(testStep.Passed);
        Assert.Equal(TestSummaryProblem.Missing, testStep.Problem);
        Assert.Null(testStep.TestsRan);
        Assert.Contains("## `flutter test`: başarısız (test özeti yok)", report.ToMarkdown());
    }

    [Fact]
    public async Task Final_summary_preserves_skip_and_failure_counts_and_stops_before_apk()
    {
        const string output = "00:01 +2: ilerleme\n00:02 +3 ~1 -2: Some tests failed.\n";
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? output : "");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.False(report.Passed);
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test"], _commands.Calls);
        Assert.Equal(_commands.Calls, report.Steps.Select(s => s.Command));

        var testStep = report.Steps[^1];
        Assert.Equal(0, testStep.ExitCode);
        Assert.False(testStep.Passed);
        Assert.Equal(TestSummaryProblem.Failures, testStep.Problem);
        Assert.Equal(3, testStep.TestsRan);
        Assert.Equal(1, testStep.Skipped);
        Assert.Equal(2, testStep.FailedTests);
        Assert.Equal(1, report.SkippedTests);

        var markdown = report.ToMarkdown();
        Assert.Contains("Kapatılmış test: 1.", markdown);
        Assert.Contains("## `flutter test`: başarısız (başarısız test: 2)", markdown);
    }
}
