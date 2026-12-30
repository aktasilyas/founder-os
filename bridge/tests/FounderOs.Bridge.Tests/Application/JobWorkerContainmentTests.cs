using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

/// <summary>Koşudan süreç kalmış olabilirse (<see cref="ProcessContainmentException.MayStillRun"/>) işçi git'e dokunmaz (#491).</summary>
public sealed partial class JobWorkerTests
{
    private static ProcessContainmentException StillRunning() => new(ChildProcessJob.RunNotEndedMessage) { MayStillRun = true };

    /// <summary>Başka projenin işi, git'e ve ajana dokunmadan aynı iletiyle düşer.</summary>
    private async Task AssertNextJobIsRefused(int gitCalls)
    {
        var agentRuns = _runner.Specs.Count;
        // Proje ayrı bir sahte git'le kurulur: işçinin git'i yalnız işçinin çağrılarını saysın.
        var next = await NewProject("baska", git: new FakeGitClient());
        next = await WaitForStatus(next.Id, s => s is not (JobStatus.Queued or JobStatus.Running));

        Assert.Equal(JobStatus.Failed, next.Status);
        Assert.Equal(ChildProcessJob.RunNotEndedMessage, next.Error);
        Assert.Equal(gitCalls, _git.Calls.Count);
        Assert.Equal(agentRuns, _runner.Specs.Count);
    }

    [Fact]
    public async Task Agent_run_that_may_still_run_fails_without_saving_and_blocks_the_next_job()
    {
        var gitCalls = -1;
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec =>
        {
            if (WriteFileInDevelop(spec) is not { } script)
            {
                return null;
            }
            script.Act!(spec.WorkingDirectory);
            gitCalls = _git.Calls.Count;
            throw StillRunning();
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("deneme");

            Assert.Equal(JobStatus.Failed, develop.Status);
            Assert.Equal(ChildProcessJob.RunNotEndedMessage, develop.Error);
            Assert.Equal(gitCalls, _git.Calls.Count);
            Assert.True(File.Exists(Path.Combine(Dir("deneme"), "lib", "ozellik.dart")));
            await AssertNextJobIsRefused(gitCalls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Verify_command_that_may_still_run_fails_without_saving_and_blocks_the_next_job()
    {
        var gitCalls = -1;
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec =>
        {
            var script = WriteFileInDevelop(spec);
            if (script is not null)
            {
                File.WriteAllText(Path.Combine(spec.WorkingDirectory, "pubspec.yaml"), "name: deneme\n");
            }
            return script;
        };
        _commands.Handler = (_, _) =>
        {
            gitCalls = _git.Calls.Count;
            throw StillRunning();
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await RunThroughDevelop("deneme");
            var verify = await WaitForLatest("deneme", Is(Stage.Verify, JobStatus.Failed));

            Assert.Equal(ChildProcessJob.RunNotEndedMessage, verify.Error);
            Assert.Single(_commands.Calls);
            Assert.Equal(gitCalls, _git.Calls.Count);
            await AssertNextJobIsRefused(gitCalls);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Git_process_that_may_still_run_while_saving_partial_work_blocks_the_next_job()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec => WriteFileInDevelop(spec) is { } script ? script with { Lines = [], ExitCode = 1 } : null;
        _git.CommitError = message => message == WipMessage ? StillRunning() : null;
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("deneme");

            Assert.Equal(JobStatus.Failed, develop.Status);
            Assert.Contains(ChildProcessJob.RunNotEndedMessage, develop.Error);
            Assert.Equal($"commit {WipMessage}", _git.Calls[^1]);
            await AssertNextJobIsRefused(_git.Calls.Count);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }

    [Fact]
    public async Task Containment_failure_with_a_stopped_process_still_saves_partial_work_and_the_next_job_runs()
    {
        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec =>
        {
            if (WriteFileInDevelop(spec) is not { } script)
            {
                return null;
            }
            script.Act!(spec.WorkingDirectory);
            throw new ProcessContainmentException(ChildProcessJob.ContainmentFailedMessage);
        };
        var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            var develop = await RunThroughDevelop("deneme");

            Assert.Equal(JobStatus.Failed, develop.Status);
            Assert.Equal("Koşu başlatılamadı: " + ChildProcessJob.ContainmentFailedMessage, develop.Error);
            Assert.Contains((BranchOf(develop), WipMessage), _git.Commits);

            var next = await NewProject("baska");
            next = await WaitForStatus(next.Id, s => s is not (JobStatus.Queued or JobStatus.Running));
            Assert.Equal(JobStatus.Done, next.Status);
        }
        finally
        {
            await worker.StopAsync(Ct);
        }
    }
}
