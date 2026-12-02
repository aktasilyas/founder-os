using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

/// <summary>
/// EventHub testleri paralel koşmaz: xUnit bu koleksiyonu paralel koleksiyonlar bittikten sonra tek başına koşturur.
/// Canlı okumanın kanal devamı iş parçacığı havuzunda çalışır; takım açılışındaki havuz yığılmasından ayrı tutulur (KT-1).
/// </summary>
[CollectionDefinition("EventHub", DisableParallelization = true)]
public sealed class EventHubCollection;

[Collection("EventHub")]
public sealed class EventHubTests : IDisposable
{
    private static readonly TimeSpan ReadTimeout = TimeSpan.FromSeconds(10);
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

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeAsync(job.Id, 1, cts.Token).GetAsyncEnumerator())
        {
            var first = StartReading(reader, () => hub.SubscriberCount(job.Id));
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "4", default));
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "5", default));
            received = await ReadUntilAsync(reader, first, e => e.Seq == 5);
        }

        Assert.Equal([2L, 3L, 4L, 5L], received.Select(e => e.Seq));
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

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeAsync(job.Id, 0, cts.Token).GetAsyncEnumerator())
        {
            var first = StartReading(reader, () => hub.SubscriberCount(job.Id));
            // Abone canlı kanala kayıtlı ve depo okuması bekletiliyor: bu arada iki olay yazılıp yayınlanır.
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "2", default));
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "3", default));
            gate.SetResult();
            received = await ReadUntilAsync(reader, first, e => e.Seq == 3);
        }

        Assert.Equal([1L, 2L, 3L], received.Select(e => e.Seq));
    }

    [Fact]
    public async Task Events_of_other_jobs_are_not_delivered()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        var a = await store.CreateAsync("a", Stage.Research, "x", default);
        var b = await store.CreateAsync("b", Stage.Research, "y", default);
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeAsync(a.Id, 1, cts.Token).GetAsyncEnumerator())
        {
            var first = StartReading(reader, () => hub.SubscriberCount(a.Id));
            hub.Publish(await store.AppendEventAsync(b.Id, "sef", EventType.Message, "b", default));
            hub.Publish(await store.AppendEventAsync(a.Id, "sef", EventType.Message, "a", default));
            received = await ReadUntilAsync(reader, first, _ => true);
        }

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

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeProjectAsync("a", replayFrom, cts.Token).GetAsyncEnumerator())
        {
            var started = StartReading(reader, () => hub.ProjectSubscriberCount("a"));
            var second = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "x"), default))!;
            hub.Publish(await store.AppendEventAsync(second.Id, "sef", EventType.Message, "4", default));
            // Aynı olay iki kez yayınlansa da bir kez gelir.
            var five = await store.AppendEventAsync(second.Id, "sef", EventType.Message, "5", default);
            hub.Publish(five);
            hub.Publish(five);
            received = await ReadUntilAsync(reader, started, e => e.Text == "5");
        }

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

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeProjectAsync("a", 0, cts.Token).GetAsyncEnumerator())
        {
            var first = StartReading(reader, () => hub.ProjectSubscriberCount("a"));
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "2", default));
            hub.Publish(await store.AppendEventAsync(job.Id, "sef", EventType.Message, "3", default));
            gate.SetResult();
            received = await ReadUntilAsync(reader, first, e => e.Text == "3");
        }

        Assert.Equal(["Sıraya alındı", "2", "3"], received.Select(e => e.Text));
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

        List<BridgeEvent> received;
        await using (var reader = hub.SubscribeProjectAsync("a", after, cts.Token).GetAsyncEnumerator())
        {
            var first = StartReading(reader, () => hub.ProjectSubscriberCount("a"));
            hub.Publish(await store.AppendEventAsync(b.Id, "sef", EventType.Message, "b", default));
            hub.Publish(await store.AppendEventAsync(a.Id, "sef", EventType.Message, "a", default));
            received = await ReadUntilAsync(reader, first, _ => true);
        }

        Assert.Equal("a", Assert.Single(received).Text);
    }

    [Fact]
    public async Task Reconnected_job_stream_replays_after_consumed_seq_and_unsubscribes_on_cancellation()
    {
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        await store.CreateAsync("b", Stage.Research, "y", default);
        var job = await store.CreateAsync("a", Stage.Research, "x", default);
        using var cts = new CancellationTokenSource(ReadTimeout);

        long cursor;
        await using (var original = hub.SubscribeAsync(job.Id, 0, cts.Token).GetAsyncEnumerator())
        {
            var queued = Assert.Single(await store.ReadEventsAsync(job.Id, 0, cts.Token));
            await AssertNextAsync(original, queued);
            Assert.NotEqual(original.Current.GlobalId, original.Current.Seq);
            cursor = original.Current.Seq;
        }
        Assert.Equal(0, hub.SubscriberCount(job.Id));

        var firstMissed = await store.AppendEventAsync(job.Id, "sef", EventType.Message, "ilk", cts.Token);
        var secondMissed = await store.AppendEventAsync(job.Id, "sef", EventType.Message, "ikinci", cts.Token);

        var reconnected = new EventHub(_db.CreateStore());
        await using var reader = reconnected.SubscribeAsync(job.Id, cursor, cts.Token).GetAsyncEnumerator();
        await AssertNextAsync(reader, firstMissed);
        await AssertNextAsync(reader, secondMissed);

        // İlk canlı işaretten önce fazladan bir olay gelmemeli.
        var marker = await store.AppendEventAsync(job.Id, "sef", EventType.Message, "canlı", cts.Token);
        reconnected.Publish(marker);
        await AssertNextAsync(reader, marker);
        await AssertCancellationUnsubscribesAsync(reader, cts, () => reconnected.SubscriberCount(job.Id));
    }

    [Fact]
    public async Task Reconnected_project_stream_replays_after_consumed_global_id_and_unsubscribes_on_cancellation()
    {
        const string projectId = "a";
        var store = _db.CreateStore();
        var hub = new EventHub(store);
        using var cts = new CancellationTokenSource(ReadTimeout);
        var (_, first) = (await store.CreateProjectAsync(projectId, "A", "x", cts.Token))!.Value;
        var (_, other) = (await store.CreateProjectAsync("b", "B", "y", cts.Token))!.Value;
        await store.TryMoveAsync(first.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "başladı", cts.Token);
        await store.TryMoveAsync(first.Id, JobStatus.Running, JobStatus.Done, new JobPatch(), "kopru", EventType.Status, "bitti", cts.Token);
        var second = (await store.CreateNextAsync(first.Id, new NextJob(Stage.Scope, "x"), cts.Token))!;
        var history = await store.ReadProjectEventsAsync(projectId, 0, cts.Token);

        long cursor;
        await using (var original = hub.SubscribeProjectAsync(projectId, history[^2].GlobalId, cts.Token).GetAsyncEnumerator())
        {
            await AssertNextAsync(original, history[^1]);
            Assert.Equal(second.Id, original.Current.JobId);
            Assert.NotEqual(original.Current.Seq, original.Current.GlobalId);
            cursor = original.Current.GlobalId;
        }
        Assert.Equal(0, hub.ProjectSubscriberCount(projectId));

        var firstMissed = await store.AppendEventAsync(first.Id, "sef", EventType.Message, "ilk", cts.Token);
        await store.AppendEventAsync(other.Id, "sef", EventType.Message, "başka proje", cts.Token);
        var secondMissed = await store.AppendEventAsync(second.Id, "sef", EventType.Message, "ikinci", cts.Token);

        var reconnected = new EventHub(_db.CreateStore());
        await using var reader = reconnected.SubscribeProjectAsync(projectId, cursor, cts.Token).GetAsyncEnumerator();
        await AssertNextAsync(reader, firstMissed);
        await AssertNextAsync(reader, secondMissed);

        var marker = await store.AppendEventAsync(second.Id, "sef", EventType.Message, "canlı", cts.Token);
        reconnected.Publish(marker);
        await AssertNextAsync(reader, marker);
        await AssertCancellationUnsubscribesAsync(reader, cts, () => reconnected.ProjectSubscriberCount(projectId));
    }

    private static async Task AssertNextAsync(IAsyncEnumerator<BridgeEvent> reader, BridgeEvent expected)
    {
        Assert.True(await reader.MoveNextAsync().AsTask().WaitAsync(ReadTimeout));
        Assert.Equal(expected, reader.Current);
    }

    private static async Task AssertCancellationUnsubscribesAsync(
        IAsyncEnumerator<BridgeEvent> reader, CancellationTokenSource cts, Func<int> subscriberCount)
    {
        var pending = reader.MoveNextAsync().AsTask();
        var wasWaiting = !pending.IsCompleted;
        var countBeforeCancellation = subscriberCount();

        cts.Cancel();

        await Assert.ThrowsAnyAsync<OperationCanceledException>(() => pending.WaitAsync(ReadTimeout));
        Assert.True(wasWaiting, "Canlı okuma iptalden önce bekliyor olmalı.");
        Assert.Equal(1, countBeforeCancellation);
        Assert.Equal(0, subscriberCount());
    }

    /// <summary>
    /// İlk okumayı test iş parçacığında başlatır. Abonelik canlı kanala ilk <c>await</c>'ten önce kaydolduğundan
    /// kayıt bu çağrı dönmeden tamamdır; iş parçacığı havuzunun zamanlamasını beklemek gerekmez.
    /// </summary>
    private static Task<bool> StartReading(IAsyncEnumerator<BridgeEvent> reader, Func<int> subscriberCount)
    {
        var first = reader.MoveNextAsync().AsTask();
        Assert.Equal(1, subscriberCount());
        return first;
    }

    /// <summary>Olayları sırayla, <paramref name="isLast"/> tutan olay dahil toplar; her okuma <see cref="ReadTimeout"/> ile sınırlıdır.</summary>
    private static async Task<List<BridgeEvent>> ReadUntilAsync(
        IAsyncEnumerator<BridgeEvent> reader, Task<bool> first, Func<BridgeEvent, bool> isLast)
    {
        var received = new List<BridgeEvent>();
        var next = first;
        while (true)
        {
            Assert.True(await next.WaitAsync(ReadTimeout));
            received.Add(reader.Current);
            if (isLast(reader.Current))
            {
                return received;
            }
            next = reader.MoveNextAsync().AsTask();
        }
    }
}
