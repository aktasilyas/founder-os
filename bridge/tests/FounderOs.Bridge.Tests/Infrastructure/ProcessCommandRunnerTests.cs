using FounderOs.Bridge.Infrastructure;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class ProcessCommandRunnerTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly ProcessCommandRunner _runner = new(NullLogger<ProcessCommandRunner>.Instance);

    public void Dispose() => _runner.Dispose();

    [Fact]
    public async Task Runs_without_shell_and_returns_exit_code_and_output()
    {
        var ok = await _runner.RunAsync(Path.GetTempPath(), "git", ["--version"], TimeSpan.FromMinutes(1), Ct);
        var bad = await _runner.RunAsync(Path.GetTempPath(), "git", ["olmayan-komut"], TimeSpan.FromMinutes(1), Ct);

        Assert.Equal(0, ok.ExitCode);
        Assert.StartsWith("git version", ok.Output);
        Assert.NotEqual(0, bad.ExitCode);
        Assert.Contains("olmayan-komut", bad.Output); // stderr de toplanır
    }

    [Fact]
    public async Task Child_does_not_see_parent_canary_variable()
    {
        Environment.SetEnvironmentVariable("CANARY_PROC", "CANARY-PROC-5555");
        try
        {
            var result = await _runner.RunAsync(Path.GetTempPath(), "cmd", ["/c", "set"], TimeSpan.FromMinutes(1), Ct);

            Assert.Equal(0, result.ExitCode);
            Assert.DoesNotContain("CANARY-", result.Output);
            Assert.Contains("PATH=", result.Output);
        }
        finally
        {
            Environment.SetEnvironmentVariable("CANARY_PROC", null);
        }
    }

    [Fact]
    public async Task Timeout_kills_and_throws()
    {
        await Assert.ThrowsAsync<TimeoutException>(() =>
            _runner.RunAsync(Path.GetTempPath(), "ping", ["-n", "30", "127.0.0.1"], TimeSpan.FromMilliseconds(300), Ct));
    }

    [Fact]
    public void Bare_name_is_resolved_to_bat_when_only_bat_exists()
    {
        var dir = Path.Combine(Path.GetTempPath(), "founder-os-bridge-tests", "path-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(dir);
        try
        {
            File.WriteAllText(Path.Combine(dir, "flutter.bat"), "@echo off\n");

            Assert.Equal(Path.Combine(dir, "flutter.bat"), ProcessCommandRunner.ResolveExecutable("flutter", dir));
            Assert.Equal("flutter", ProcessCommandRunner.ResolveExecutable("flutter", Path.Combine(dir, "yok")));
            Assert.Equal(@"C:\x\flutter.bat", ProcessCommandRunner.ResolveExecutable(@"C:\x\flutter.bat", dir));
        }
        finally
        {
            Directory.Delete(dir, recursive: true);
        }
    }
}
