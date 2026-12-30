using System.ComponentModel;
using System.Diagnostics;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging.Abstractions;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary>
/// Koşucu, başlattığı ağaçtan yaşayan süreç bırakmadan döner (#491). Torun, ara süreci (PowerShell) öldükten sonra yaşar ve koşucunun
/// borularını tutmaz: süreç ağacını gezen bir durdurma onu bulamaz, olağan bitiş de zaman aşımına dönüşmez.
/// </summary>
public sealed class RunProcessesTests : IDisposable
{
    private const string WindowsReason = "Job Object ve cmd, PowerShell, ping süreçleri.";

    /// <summary>Torunun ömründen (120 saniye) kısa: torun boruyu tutsaydı olağan bitiş testi zaman aşımıyla düşerdi.</summary>
    private static readonly TimeSpan Long = TimeSpan.FromSeconds(60);

    /// <summary>PowerShell'in torunu başlatmasına çoğunlukla yeter; yetmezse <see cref="TimesOut"/> bir kez daha uzun süreyle koşar.</summary>
    private static readonly TimeSpan Short = TimeSpan.FromSeconds(15);

    private readonly TempDir _tmp = new("kosu");

    private string PidFile => _tmp.Combine("torun.pid");

    public void Dispose()
    {
        if (Grandchild() is { } left)
        {
            using (left)
            {
                left.Kill();
            }
        }
        _tmp.Dispose();
    }

    [WindowsFact(WindowsReason)]
    public Task Agent_runner_ends_the_grandchild_on_normal_exit_twice_in_a_row() => NormalExitTwice(RunAgent);

    [WindowsFact(WindowsReason)]
    public Task Command_runner_ends_the_grandchild_on_normal_exit_twice_in_a_row() => NormalExitTwice(RunCommand);

    [WindowsFact(WindowsReason)]
    public Task Agent_runner_ends_the_grandchild_on_error_exit() => ErrorExit(RunAgent);

    [WindowsFact(WindowsReason)]
    public Task Command_runner_ends_the_grandchild_on_error_exit() => ErrorExit(RunCommand);

    [WindowsFact(WindowsReason)]
    public Task Agent_runner_ends_the_grandchild_on_timeout() => TimesOut(RunAgent);

    [WindowsFact(WindowsReason)]
    public Task Command_runner_ends_the_grandchild_on_timeout() => TimesOut(RunCommand);

    [WindowsFact(WindowsReason)]
    public Task Agent_runner_ends_the_grandchild_on_cancellation() => Cancelled(RunAgent);

    [WindowsFact(WindowsReason)]
    public Task Command_runner_ends_the_grandchild_on_cancellation() => Cancelled(RunCommand);

    [WindowsFact(WindowsReason)]
    public async Task Agent_runner_ends_the_grandchild_when_the_line_handler_throws()
    {
        var script = WriteWindowsScript("echo satir", "ping -n 120 127.0.0.1 > nul");
        using var runner = AgentRunner(script);

        await Assert.ThrowsAsync<InvalidDataException>(() =>
            runner.RunAsync(Spec(Long), _ => throw new InvalidDataException("sahte"), CancellationToken.None));

        AssertGrandchildDied();
    }

    [WindowsFact(WindowsReason)]
    public async Task Another_process_in_the_shared_job_survives_the_run()
    {
        var psi = new ProcessStartInfo("ping", ["-n", "120", "127.0.0.1"])
        {
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardOutput = true,
        };
        using var bystander = Process.Start(psi)!;
        try
        {
            TestJobs.Shared.Add(bystander);

            Assert.Equal(0, await RunCommand(WriteWindowsScript("exit /b 0"), Long, CancellationToken.None));

            AssertGrandchildDied();
            Assert.False(bystander.WaitForExit(500), "Ortak işteki başka süreç koşu bitince ölmemeli.");
        }
        finally
        {
            if (!bystander.HasExited)
            {
                bystander.Kill();
            }
        }
    }

    [Theory]
    [InlineData("basari")]
    [InlineData("iptal")]
    [InlineData("zaman-asimi")]
    public async Task Agent_runner_reports_processes_that_could_not_be_ended(string outcome)
    {
        var job = new StubRunJob(() => false);
        using var runner = new ClaudeCliRunner(new BridgeOptions { ClaudePath = WriteStub(waits: outcome != "basari") },
            NullLogger<ClaudeCliRunner>.Instance, TestJobs.Shared, () => job);
        using var cts = new CancellationTokenSource();
        if (outcome == "iptal")
        {
            cts.CancelAfter(500);
        }

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
            runner.RunAsync(Spec(outcome == "zaman-asimi" ? TimeSpan.FromMilliseconds(500) : Long), _ => Task.CompletedTask, cts.Token));

        AssertNotEnded(ex, job);
    }

    [Theory]
    [InlineData("basari")]
    [InlineData("iptal")]
    [InlineData("zaman-asimi")]
    public async Task Command_runner_reports_processes_that_could_not_be_ended(string outcome)
    {
        var job = new StubRunJob(() => false);
        using var runner = new ProcessCommandRunner(NullLogger<ProcessCommandRunner>.Instance, TestJobs.Shared, () => job);
        using var cts = new CancellationTokenSource();
        if (outcome == "iptal")
        {
            cts.CancelAfter(500);
        }

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
            runner.RunAsync(_tmp.Path, WriteStub(waits: outcome != "basari"), [],
                outcome == "zaman-asimi" ? TimeSpan.FromMilliseconds(500) : Long, cts.Token));

        AssertNotEnded(ex, job);
    }

    [Fact]
    public async Task Failing_end_call_counts_as_not_ended_and_keeps_the_cause()
    {
        var cause = new Win32Exception(5, "sahte sonlandırma reddi");

        var ex = await Assert.ThrowsAsync<ProcessContainmentException>(() =>
            ProcessContainment.EndRunAsync(new StubRunJob(() => throw cause), NullLogger.Instance));

        Assert.True(ex.MayStillRun);
        Assert.Equal(ChildProcessJob.RunNotEndedMessage, ex.Message);
        Assert.Same(cause, ex.InnerException);
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public void Failed_attach_says_whether_the_process_may_still_run(bool stopped)
    {
        using var process = new Process();

        var ex = Assert.Throws<ProcessContainmentException>(() =>
            ProcessContainment.Attach(new ThrowingJob(), process, null, stop: _ => stopped));

        Assert.Equal(!stopped, ex.MayStillRun);
        Assert.Equal(stopped ? ChildProcessJob.ContainmentFailedMessage : ChildProcessJob.ContainmentNotStoppedMessage, ex.Message);
    }

    [Fact]
    public async Task Empty_job_is_already_ended()
    {
        using var job = new ChildProcessJob();

        Assert.True(await job.EndAsync(TimeSpan.FromSeconds(5)));
    }

    private delegate Task<int> Run(string script, TimeSpan timeout, CancellationToken ct);

    private async Task NormalExitTwice(Run run)
    {
        var script = WriteWindowsScript("exit /b 0");
        for (var i = 0; i < 2; i++)
        {
            // Zaman aşımı olsaydı TimeoutException atılırdı.
            Assert.Equal(0, await run(script, Long, CancellationToken.None));

            AssertGrandchildDied();
            File.Delete(PidFile);
        }
    }

    private async Task ErrorExit(Run run)
    {
        Assert.Equal(7, await run(WriteWindowsScript("exit /b 7"), Long, CancellationToken.None));

        AssertGrandchildDied();
    }

    private async Task TimesOut(Run run)
    {
        var script = WriteWindowsScript("ping -n 120 127.0.0.1 > nul");
        await Assert.ThrowsAsync<TimeoutException>(() => run(script, Short, CancellationToken.None));
        if (ReadPid() is null)
        {
            // Soğuk PowerShell başlangıcı CI'da 15 saniyeyi aşabiliyor; torun başlamadan biten koşu bir şey kanıtlamaz.
            await Assert.ThrowsAsync<TimeoutException>(() => run(script, Long, CancellationToken.None));
        }

        AssertGrandchildDied();
    }

    private async Task Cancelled(Run run)
    {
        using var cts = new CancellationTokenSource();
        var running = run(WriteWindowsScript("ping -n 120 127.0.0.1 > nul"), Long, cts.Token);
        var deadline = DateTime.UtcNow.AddSeconds(45);
        while (ReadPid() is null && DateTime.UtcNow < deadline)
        {
            await Task.Delay(50);
        }

        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => running);
        AssertGrandchildDied();
    }

    private async Task<int> RunAgent(string script, TimeSpan timeout, CancellationToken ct)
    {
        using var runner = AgentRunner(script);
        return await runner.RunAsync(Spec(timeout), _ => Task.CompletedTask, ct);
    }

    private async Task<int> RunCommand(string script, TimeSpan timeout, CancellationToken ct)
    {
        using var runner = new ProcessCommandRunner(NullLogger<ProcessCommandRunner>.Instance, TestJobs.Shared);
        return (await runner.RunAsync(_tmp.Path, script, [], timeout, ct)).ExitCode;
    }

    private static ClaudeCliRunner AgentRunner(string script) =>
        new(new BridgeOptions { ClaudePath = script }, NullLogger<ClaudeCliRunner>.Instance, TestJobs.Shared);

    private AgentRunSpec Spec(TimeSpan timeout) => new(_tmp.Path, "istem", ["Read"], ["Read"], [], _tmp.Combine("s.md"), timeout);

    /// <summary>
    /// İstemi okur, PowerShell ile bir torun (ping) başlatıp kimliğini yazar, PowerShell bitince verilen satırlarla sürer.
    /// Torun kabuk üzerinden (UseShellExecute) başlar; boru tutamaçlarını devralmaz.
    /// </summary>
    private string WriteWindowsScript(params string[] then)
    {
        const string start = "$i = [Diagnostics.ProcessStartInfo]::new('ping', '-n 120 127.0.0.1'); $i.UseShellExecute = $true; "
            + "$i.WindowStyle = 'Hidden'; $p = [Diagnostics.Process]::Start($i); [IO.File]::WriteAllText('torun.pid', [string]$p.Id)";
        var path = _tmp.Combine("kosu.cmd");
        string[] lines =
        [
            "@echo off",
            "findstr \"^\" > nul",
            "cd /d \"%~dp0\"",
            $"powershell -NoProfile -NonInteractive -Command \"{start}\" < nul",
            .. then,
        ];
        File.WriteAllText(path, string.Join("\r\n", lines) + "\r\n");
        return path;
    }

    /// <summary>Torunsuz betik; iki platformda da çalışır. <paramref name="waits"/>: kendiliğinden bitmez.</summary>
    private string WriteStub(bool waits)
    {
        if (OperatingSystem.IsWindows())
        {
            var cmd = _tmp.Combine("taklit.cmd");
            File.WriteAllText(cmd, "@echo off\r\nfindstr \"^\" > nul\r\n" + (waits ? "ping -n 60 127.0.0.1 > nul\r\n" : "") + "exit /b 0\r\n");
            return cmd;
        }
        var sh = _tmp.Combine("taklit.sh");
        File.WriteAllText(sh, "#!/bin/sh\ncat > /dev/null\n" + (waits ? "sleep 60\n" : "") + "exit 0\n");
        File.SetUnixFileMode(sh, UnixFileMode.UserRead | UnixFileMode.UserWrite | UnixFileMode.UserExecute);
        return sh;
    }

    private static void AssertNotEnded(ProcessContainmentException ex, StubRunJob job)
    {
        Assert.True(ex.MayStillRun);
        Assert.Equal(ChildProcessJob.RunNotEndedMessage, ex.Message);
        Assert.Equal(1, job.Ends);
        Assert.True(job.Disposed);
    }

    private void AssertGrandchildDied()
    {
        Assert.True(ReadPid() is not null, "Torun hiç başlamamış; test bir şey kanıtlamaz.");
        using var left = Grandchild();
        Assert.True(left is null || left.WaitForExit(1000), "Koşucu döndüğünde torun ölmüş olmalı.");
    }

    private int? ReadPid()
    {
        try
        {
            return int.TryParse(File.ReadAllText(PidFile), out var pid) ? pid : null;
        }
        catch (IOException)
        {
            return null;
        }
    }

    /// <summary>Yaşayan torun; yoksa null.</summary>
    private Process? Grandchild()
    {
        if (ReadPid() is not { } pid)
        {
            return null;
        }
        try
        {
            var process = Process.GetProcessById(pid);
            if (string.Equals(process.ProcessName, "ping", StringComparison.OrdinalIgnoreCase))
            {
                return process;
            }
            process.Dispose();
        }
        catch (Exception ex) when (ex is ArgumentException or InvalidOperationException)
        {
        }
        return null;
    }

    /// <summary>Süreç eklemez; bitirme sonucunu <paramref name="end"/> belirler.</summary>
    private sealed class StubRunJob(Func<bool> end) : IRunJob
    {
        public int Ends { get; private set; }

        public bool Disposed { get; private set; }

        public void Add(Process process)
        {
        }

        public Task<bool> EndAsync(TimeSpan timeout)
        {
            Ends++;
            return Task.FromResult(end());
        }

        public void Dispose() => Disposed = true;
    }
}
