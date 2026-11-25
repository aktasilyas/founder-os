using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class EventHubTests : IDisposable
{
    private readonly TempDb _db = new();

    public void Dispose() => _db.Dispose();

    [Fact]
    public async Task Replays_then_streams_live_without_duplicates()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        var job = await store.CreateAsync("a", Stage.Research, "x", default);
        await store.AppendEventAsync(job.Id, "sef", EventType.Message, "2", default);
        await store.AppendEventAsync(job.Id, "sef", EventType.Message, "3", default);
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<long>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeAsync(job.Id, 1, cts.Token))
            {
                received.Add(e.Seq);
                if (e.Seq == 5)
                {
                    break;
                }
            }
        });

        await WaitUntil(() => hub.SubscriberCount(job.Id) == 1);
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "4", default));
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "5", default));
        await reader;

        Assert.Equal([2L, 3L, 4L, 5L], received);
        Assert.Equal(0, hub.SubscriberCount(job.Id));
    }

    [Fact]
    public async Task Event_published_during_replay_is_not_lost_or_duplicated()
    {
        var store = _db.CreateStore();
        var gate = new TaskCompletionSource();
        var hub = new EventHub(new SlowReadStore(store, gate.Task));
        var job = await store.CreateAsync("a", Stage.Research, "x", default);
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<long>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeAsync(job.Id, 0, cts.Token))
            {
                received.Add(e.Seq);
                if (e.Seq == 3)
                {
                    break;
                }
            }
        });

        await WaitUntil(() => hub.SubscriberCount(job.Id) == 1);
        // Abone canlı kanala kayıtlı ve depo okuması bekletiliyor: bu arada iki olay yazılıp yayınlanır.
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "2", default));
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "3", default));
        gate.SetResult();
        await reader;

        Assert.Equal([1L, 2L, 3L], received);
    }

    [Fact]
    public async Task Events_of_other_jobs_are_not_delivered()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        var a = await store.CreateAsync("a", Stage.Research, "x", default);
        var b = await store.CreateAsync("b", Stage.Research, "y", default);
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<BridgeEvent>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeAsync(a.Id, 1, cts.Token))
            {
                received.Add(e);
                break;
            }
        });

        await WaitUntil(() => hub.SubscriberCount(a.Id) == 1);
        hub.Publish(await store.AppendEventAsync(b.Id, "sef", EventType.Message, "b", default));
        hub.Publish(await store.AppendEventAsync(a.Id, "sef", EventType.Message, "a", default));
        await reader;

        Assert.Equal("a", Assert.Single(received).Text);
    }

    [Fact]
    public async Task Project_stream_replays_after_global_id_then_streams_live_across_jobs()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        var (_, first) = (await store.CreateProjectAsync("a", "A", "x", default))!.Value;
        await store.TryMoveAsync(first.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "2", default);
        await store.TryMoveAsync(first.Id, JobStatus.Running, JobStatus.Done, new JobPatch(), "kopru", EventType.Status, "3", default);
        var replayFrom = (await store.ReadProjectEventsAsync("a", 0, default))[0].GlobalId;
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<BridgeEvent>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeProjectAsync("a", replayFrom, cts.Token))
            {
                received.Add(e);
                if (e.Text == "5")
                {
                    break;
                }
            }
        });

        await WaitUntil(() => hub.ProjectSubscriberCount("a") == 1);
        var second = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "x"), default))!;
        hub.Publish(await store.AppendEventAsync(second.Id, "sef", EventType.Message, "4", default));
        // Aynı olay iki kez yayınlansa da bir kez gelir.
        var five = await store.AppendEventAsync(second.Id, "sef", EventType.Message, "5", default);
        hub.Publish(five);
        hub.Publish(five);
        await reader;

        // "Sıraya alındı" olayı yayınlanmadı ama depodan tamamlandı.
        Assert.Equal(["2", "3", "Sıraya alındı", "4", "5"], received.Select(e => e.Text));
        Assert.Equal(received.Select(e => e.GlobalId).Order(), received.Select(e => e.GlobalId));
        Assert.Equal(received.Count, received.Select(e => e.GlobalId).Distinct().Count());
        Assert.Equal(0, hub.ProjectSubscriberCount("a"));
    }

    [Fact]
    public async Task Project_event_published_during_replay_is_not_lost_or_duplicated()
    {
        var store = _db.CreateStore();
        var gate = new TaskCompletionSource();
        var hub = new EventHub(new SlowReadStore(store, gate.Task));
        var (_, job) = (await store.CreateProjectAsync("a", "A", "x", default))!.Value;
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<string>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeProjectAsync("a", 0, cts.Token))
            {
                received.Add(e.Text);
                if (e.Text == "3")
                {
                    break;
                }
            }
        });

        await WaitUntil(() => hub.ProjectSubscriberCount("a") == 1);
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "2", default));
        hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "3", default));
        gate.SetResult();
        await reader;

        Assert.Equal(["Sıraya alındı", "2", "3"], received);
    }

    [Fact]
    public async Task Events_of_other_projects_are_not_delivered_to_project_stream()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        var (_, a) = (await store.CreateProjectAsync("a", "A", "x", default))!.Value;
        var (_, b) = (await store.CreateProjectAsync("ab", "AB", "y", default))!.Value;
        var after = (await store.ReadProjectEventsAsync("ab", 0, default))[^1].GlobalId;
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        var received = new List<BridgeEvent>();
        var reader = Task.Run(async () =>
        {
            await foreach (var e in hub.SubscribeProjectAsync("a", after, cts.Token))
            {
                received.Add(e);
                break;
            }
        });

        await WaitUntil(() => hub.ProjectSubscriberCount("a") == 1);
        hub.Publish(await store.AppendEventAsync(b.Id, "sef", EventType.Message, "b", default));
        hub.Publish(await store.AppendEventAsync(a.Id, "sef", EventType.Message, "a", default));
        await reader;

        Assert.Equal("a", Assert.Single(received).Text);
    }

    private static async Task WaitUntil(Func<bool> condition)
    {
        var deadline = DateTime.UtcNow.AddSeconds(5);
        while (!condition())
        {
            Assert.True(DateTime.UtcNow < deadline, "Koşul zamanında sağlanmadı.");
            await Task.Delay(10);
        }
    }
}
