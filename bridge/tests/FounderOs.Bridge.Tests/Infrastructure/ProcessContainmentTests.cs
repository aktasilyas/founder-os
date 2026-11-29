using System.ComponentModel;
using System.Diagnostics;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.Logging;

namespace FounderOs.Bridge.Tests.Infrastructure;

/// <summary><see cref="ProcessContainment.Attach(IProcessJob, Process, ILogger?)"/> iletisi gerçeği söyler ve asıl hatayı taşır.</summary>
public sealed class ProcessContainmentTests
{
    private static Process StartPing()
    {
        var psi = new ProcessStartInfo("ping", ["-n", "60", "127.0.0.1"])
        {
            UseShellExecute = false,
            CreateNoWindow = true,
            RedirectStandardOutput = true,
        };
        return Process.Start(psi)!;
    }

    [Fact]
    public void Failed_add_kills_the_process_says_stopped_and_keeps_the_cause()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        using var process = StartPing();
        var logger = new ListLogger();
        try
        {
            var ex = Assert.Throws<ProcessContainmentException>(() => ProcessContainment.Attach(new ThrowingJob(), process, logger));

            Assert.Equal(ChildProcessJob.ContainmentFailedMessage, ex.Message);
            var cause = Assert.IsType<Win32Exception>(ex.InnerException);
            Assert.Equal("CANARY-sahte job reddi", cause.Message);
            Assert.True(process.HasExited, "Süreç gerçekten çıkmış olmalı.");
            var entry = Assert.Single(logger.Entries);
            Assert.Equal(LogLevel.Error, entry.Level);
            Assert.Same(cause, entry.Exception);
        }
        finally
        {
            if (!process.HasExited)
            {
                process.Kill(entireProcessTree: true);
            }
        }
    }

    [Fact]
    public void Process_that_does_not_exit_is_reported_as_not_stopped()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        using var process = StartPing();
        try
        {
            var ex = Assert.Throws<ProcessContainmentException>(() =>
                ProcessContainment.Attach(new ThrowingJob(), process, null, stop: _ => false));

            Assert.Equal(ChildProcessJob.ContainmentNotStoppedMessage, ex.Message);
            Assert.EndsWith("durdurulamadı.", ex.Message);
            Assert.IsType<Win32Exception>(ex.InnerException);
            Assert.False(process.HasExited);
        }
        finally
        {
            if (!process.HasExited)
            {
                process.Kill(entireProcessTree: true);
            }
        }
    }

    [Fact]
    public void Stop_tree_is_true_only_when_the_process_has_exited()
    {
        if (!OperatingSystem.IsWindows())
        {
            return;
        }
        using var process = StartPing();

        Assert.True(ProcessContainment.StopTree(process));
        Assert.True(process.HasExited);
        Assert.True(ProcessContainment.StopTree(process));
        Assert.False(ProcessContainment.StopTree(new Process()));
    }

    private sealed class ListLogger : ILogger
    {
        public List<(LogLevel Level, Exception? Exception)> Entries { get; } = [];

        public IDisposable? BeginScope<TState>(TState state) where TState : notnull => null;

        public bool IsEnabled(LogLevel logLevel) => true;

        public void Log<TState>(LogLevel logLevel, EventId eventId, TState state, Exception? exception,
            Func<TState, Exception?, string> formatter) => Entries.Add((logLevel, exception));
    }
}
