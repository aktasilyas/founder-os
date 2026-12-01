using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed partial class JobWorkerTests
{
    [Fact]
    public async Task Cancelling_running_job_does_not_cancel_next_projects_job()
    {
        const string researchRole = "arastirmaci.md";
        const string secondResult = "İkinci projenin araştırma sonucu.";
        var timeout = TimeSpan.FromSeconds(15);
        var firstStarted = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var secondStarted = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var firstRelease = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);
        var secondRelease = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);

        _runner.Lines = Samples.Lines("basit");
        _runner.Script = spec => (FakeAgentRunner.RoleOf(spec), spec.WorkingDirectory) switch
        {
            (researchRole, var dir) when dir == Dir("a") => new RunScript(
                FakeAgentRunner.ResultLines("İptal edilen araştırmanın sonucu."),
                Act: _ => firstStarted.TrySetResult(),
                HoldAfterFirstLine: firstRelease.Task),
            (researchRole, var dir) when dir == Dir("b") => new RunScript(
                FakeAgentRunner.ResultLines(secondResult),
                Act: _ => secondStarted.TrySetResult(),
                HoldAfterFirstLine: secondRelease.Task),
            _ => null,
        };

        // Worker başlangıçta A'yı veritabanından kuyruğa alır.
        var first = await NewProject("a", enqueue: false);
        using var worker = CreateWorker();
        await worker.StartAsync(Ct);
        try
        {
            await firstStarted.Task.WaitAsync(timeout);
            var second = await NewProject("b");

            Assert.Equal(JobStatus.Running, (await _store.GetAsync(first.Id, Ct))!.Status);
            Assert.False(_queue.TryCancel(second.Id));
            Assert.Equal(JobStatus.Queued, (await _store.GetAsync(second.Id, Ct))!.Status);
            Assert.False(secondStarted.Task.IsCompleted);
            Assert.True(_queue.TryCancel(first.Id));

            await secondStarted.Task.WaitAsync(timeout);
            first = (await _store.GetAsync(first.Id, Ct))!;
            Assert.Equal(JobStatus.Cancelled, first.Status);
            Assert.Equal(JobStatus.Running, (await _store.GetAsync(second.Id, Ct))!.Status);
            Assert.False(_queue.TryCancel(first.Id));
            secondRelease.SetResult();

            await WaitForLatest(second.ProjectId, Is(Stage.Scope, JobStatus.WaitingGate));
            second = (await _store.GetAsync(second.Id, Ct))!;
            Assert.Equal(JobStatus.Done, second.Status);
            Assert.Equal(secondResult, second.Result);
            Assert.Single(_runner.Specs, spec =>
                spec.WorkingDirectory == Dir(second.ProjectId) && _runner.RoleRan(spec) == researchRole);

            var firstEvents = await AssertNoResultOrAdvancement(first);
            Assert.DoesNotContain(firstEvents, e => e.Type == EventType.Result);
        }
        finally
        {
            using var stopTimeout = new CancellationTokenSource(timeout);
            var stop = worker.StopAsync(stopTimeout.Token);
            firstRelease.TrySetResult();
            secondRelease.TrySetResult();
            await stop;
        }
    }
}
