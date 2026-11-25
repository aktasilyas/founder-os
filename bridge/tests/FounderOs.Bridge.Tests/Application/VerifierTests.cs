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
    public async Task Cancellation_propagates()
    {
        using var cts = new CancellationTokenSource();
        _commands.Hold = new TaskCompletionSource().Task;
        var run = new Verifier(_commands).RunAsync(_dir, cts.Token);

        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => run);
    }
}
