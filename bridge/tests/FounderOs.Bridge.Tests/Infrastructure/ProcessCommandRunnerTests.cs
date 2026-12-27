using System.Diagnostics;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Infrastructure;

[Collection(ChildProcessProbe.CollectionName)]
public sealed class ProcessCommandRunnerTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly ProcessCommandRunner _runner = new(NullLogger<ProcessCommandRunner>.Instance, TestJobs.Shared);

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

    [WindowsFact("Çocuk süreç ortamını cmd /c set ile okur.")]
    public async Task Child_does_not_see_parent_canary_variable()
    {
        Environment.SetEnvironmentVariable("CANARY_PROC", "CANARY-PROC-5555");
        try
        {
            var result = await _runner.RunAsync(Path.GetTempPath(), "cmd", ["/c", "set"], TimeSpan.FromMinutes(1), Ct);

            Assert.Equal(0, result.ExitCode);
            Assert.DoesNotContain("CANARY-", result.Output);
            Assert.Contains("PATH=", result.Output, StringComparison.OrdinalIgnoreCase);
        }
        finally
        {
            Environment.SetEnvironmentVariable("CANARY_PROC", null);
        }
    }

    [WindowsFact("Zaman aşımı için Windows ping komutunun -n seçeneğini kullanır.")]
    public async Task Timeout_kills_and_throws()
    {
        await Assert.ThrowsAsync<TimeoutException>(() =>
            _runner.RunAsync(Path.GetTempPath(), "ping", ["-n", "30", "127.0.0.1"], TimeSpan.FromMilliseconds(300), Ct));
    }

    [Fact]
    public async Task Job_add_failure_kills_the_process_tree_and_throws()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        var pings = new List<Process>();
        var job = new ThrowingJob(cmd =>
        {
            var deadline = DateTime.UtcNow.AddSeconds(10);
            while (pings.Count == 0 && DateTime.UtcNow < deadline)
            {
                Thread.Sleep(100);
                pings.AddRange(ProcessTree.ChildrenOf(cmd.Id, "PING.EXE"));
            }
        });
        using var runner = new ProcessCommandRunner(NullLogger<ProcessCommandRunner>.Instance, job);
        try
        {
            var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
                runner.RunAsync(Path.GetTempPath(), "cmd", ["/c", "ping", "-n", "30", "127.0.0.1"], TimeSpan.FromMinutes(1), Ct));

            Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
            Assert.Equal(1, job.Calls);
            Assert.NotEmpty(pings);
            foreach (var ping in pings)
            {
                Assert.True(ping.WaitForExit(5000), "ping 5 saniye içinde ölmeli.");
            }
        }
        finally
        {
            foreach (var ping in pings)
            {
                if (!ping.HasExited)
                {
                    ping.Kill();
                }
                ping.Dispose();
            }
        }
    }

    [Fact]
    public async Task Uncontained_runner_without_job_starts_nothing_and_throws()
    {
        Assert.False(ChildProcessJob.IsContained);
        using var tmp = new TempDir("contain");
        var marker = tmp.Combine("BASLADI");
        using var runner = new ProcessCommandRunner(NullLogger<ProcessCommandRunner>.Instance);

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
            runner.RunAsync(tmp.Path, "cmd", ["/c", "echo x>" + marker], TimeSpan.FromMinutes(1), Ct));

        Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
        Assert.False(File.Exists(marker));
    }

    [Fact]
    public async Task There_is_no_setting_that_turns_containment_off()
    {
        Assert.Null(typeof(BridgeOptions).GetProperty("ContainSelf"));
        Assert.DoesNotContain(typeof(BridgeOptions).GetProperties(), p => p.Name.Contains("Contain", StringComparison.OrdinalIgnoreCase));
        using var tmp = new TempDir("contain");
        var marker = tmp.Combine("BASLADI");
        Environment.SetEnvironmentVariable("Bridge__ContainSelf", "false");
        try
        {
            using var runner = new ProcessCommandRunner(NullLogger<ProcessCommandRunner>.Instance);

            await Assert.ThrowsAsync<ProcessContainmentException>(() =>
                runner.RunAsync(tmp.Path, "cmd", ["/c", "echo x>" + marker], TimeSpan.FromMinutes(1), Ct));

            Assert.False(ChildProcessJob.IsContained);
            Assert.False(File.Exists(marker));
        }
        finally
        {
            Environment.SetEnvironmentVariable("Bridge__ContainSelf", null);
        }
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

    [Theory]
    [InlineData("Bridge__Token")]
    [InlineData("bridge__token")]
    public async Task Child_sees_exactly_the_allowed_names_and_no_secret(string tokenName)
    {
        var windows = OperatingSystem.IsWindows();
        // cmd istem biçimini (PROMPT) kendi ortamına kendisi yazar; `env` hiçbir ad eklemez.
        string[] addedByShell = windows ? ["PROMPT"] : [];

        var output = await ChildProcessProbe.RunWithCanariesAsync(tokenName, async () =>
        {
            var result = windows
                ? await _runner.RunAsync(Path.GetTempPath(), "cmd", ["/c", "set"], TimeSpan.FromMinutes(1), Ct)
                : await _runner.RunAsync(Path.GetTempPath(), "env", [], TimeSpan.FromMinutes(1), Ct);
            Assert.Equal(0, result.ExitCode);
            return result.Output;
        });

        ChildProcessProbe.AssertNames(output, [], addedByShell);
    }
}
