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
    public async Task All_three_pass()
    {
        var report = await Run();

        Assert.True(report.Ran);
        Assert.True(report.Passed);
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test"], report.Steps.Select(s => s.Command));
        Assert.Equal(["flutter pub get", "flutter analyze", "flutter test"], _commands.Calls);
        Assert.All(report.Steps, s => Assert.Equal(0, s.ExitCode));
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
            return new CommandResult(0, "");
        };

        await new Verifier(_commands).RunAsync(_dir, Ct, step =>
        {
            seen.Add("bitti " + step.Command);
            return Task.CompletedTask;
        });

        Assert.Equal(
            ["koşu flutter pub get", "bitti flutter pub get", "koşu flutter analyze", "bitti flutter analyze", "koşu flutter test", "bitti flutter test"],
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
    [Trait("F0-5", "acik")]
    public async Task F0_5_bugun_zero_tests_passes()
    {
        // F0-5 kapısı gelince: hiç test koşmadıysa (+0) doğrulama geçmemeli.
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "00:00 +0: All tests passed!\n" : "");

        var report = await Run();

        Assert.True(report.Ran);
        Assert.True(report.Passed);
        Assert.Equal(0, report.SkippedTests);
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
    [Trait("F0-5", "acik")]
    public async Task F0_5_bugun_no_summary_line_with_exit_zero_passes()
    {
        // F0-5 kapısı gelince: özet satırı yoksa (test koşmadı) doğrulama geçmemeli.
        _commands.Handler = (_, c) => new CommandResult(0, c == "flutter test" ? "No tests ran.\n" : "");

        var report = await Run();

        Assert.True(report.Passed);
        Assert.Equal(0, report.SkippedTests);
        Assert.DoesNotContain("Kapatılmış test", report.ToMarkdown());
    }
}
