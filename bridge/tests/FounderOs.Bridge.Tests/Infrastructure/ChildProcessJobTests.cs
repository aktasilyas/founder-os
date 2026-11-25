using System.Diagnostics;
using FounderOs.Bridge.Infrastructure;

namespace FounderOs.Bridge.Tests.Infrastructure;

public sealed class ChildProcessJobTests
{
    [Fact]
    public void Disposing_the_job_kills_added_children()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        var psi = new ProcessStartInfo("ping", ["-n", "60", "127.0.0.1"])
        {
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardOutput = true,
        };
        using var child = Process.Start(psi)!;
        try
        {
            var job = new ChildProcessJob();
            job.Add(child);
            Assert.False(child.HasExited);

            job.Dispose();

            Assert.True(child.WaitForExit(5000), "Çocuk süreç tutamaç kapanınca 5 saniye içinde ölmeli.");
        }
        finally
        {
            if (!child.HasExited)
            {
                child.Kill(entireProcessTree: true);
            }
        }
    }

    [Fact]
    public void Adding_an_exited_process_does_not_throw_and_dispose_is_idempotent()
    {
        var psi = new ProcessStartInfo(OperatingSystem.IsWindows() ? "cmd" : "true")
        {
            UseShellExecute = false,
            CreateNoWindow = true,
        };
        if (OperatingSystem.IsWindows())
        {
            psi.ArgumentList.Add("/c");
            psi.ArgumentList.Add("exit");
        }
        using var child = Process.Start(psi)!;
        child.WaitForExit();
        var job = new ChildProcessJob();

        job.Add(child);
        job.Dispose();
        job.Dispose();
    }
}
