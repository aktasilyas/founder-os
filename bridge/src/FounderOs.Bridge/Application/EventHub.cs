using System.Collections.Concurrent;
using System.Runtime.CompilerServices;
using System.Threading.Channels;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

/// <summary>Yazılmış olayları canlı abonelere dağıtır. Olayı yayınlamadan önce depoya yazmak çağıranın işidir.</summary>
public sealed class EventHub(IJobStore store)
{
    private readonly ConcurrentDictionary<Guid, ConcurrentDictionary<Channel<BridgeEvent>, byte>> _subscribers = new();

    // Proje aboneleri her olayı alır; projeye ait olup olmadığını abone kendisi ayıklar (olay proje kimliği taşımaz).
    private readonly ConcurrentDictionary<string, ConcurrentDictionary<Channel<BridgeEvent>, byte>> _projectSubscribers = new();

    public void Publish(BridgeEvent e)
    {
        if (_subscribers.TryGetValue(e.JobId, out var channels))
        {
            foreach (var channel in channels.Keys)
            {
                channel.Writer.TryWrite(e);
            }
        }
        foreach (var projectChannels in _projectSubscribers.Values)
        {
            foreach (var channel in projectChannels.Keys)
            {
                channel.Writer.TryWrite(e);
            }
        }
    }

    /// <summary>İşin depodaki bütün olaylarını yayınlar (ör. depo "Sıraya alındı" olayını yazıp yayınlamadığında). Abonelikler yinelemeyi atar.</summary>
    public async Task PublishStoredAsync(Guid jobId, CancellationToken ct)
    {
        foreach (var e in await store.ReadEventsAsync(jobId, 0, ct))
        {
            Publish(e);
        }
    }

    public int SubscriberCount(Guid jobId) => _subscribers.TryGetValue(jobId, out var c) ? c.Count : 0;

    public int ProjectSubscriberCount(string projectId) => _projectSubscribers.TryGetValue(projectId, out var c) ? c.Count : 0;

    /// <summary>
    /// Projenin bütün işlerinin olayları: önce depodan <paramref name="afterGlobalId"/> sonrası, ardından canlı;
    /// <see cref="BridgeEvent.GlobalId"/> sırasıyla, yineleme ve boşluk yok. Canlı olay yalnız uyandırır: projeye
    /// aitse son verilenden sonrası depodan okunur. Yazmalar tek yazıcıyla sıralı olduğundan yayınlanmış bir olayın
    /// öncekileri depoda hazırdır; yayınlanmamış olaylar (ör. "Sıraya alındı") da böylece akışa girer.
    /// </summary>
    public async IAsyncEnumerable<BridgeEvent> SubscribeProjectAsync(string projectId, long afterGlobalId,
        [EnumeratorCancellation] CancellationToken ct)
    {
        var channel = Channel.CreateUnbounded<BridgeEvent>(new UnboundedChannelOptions { SingleReader = true });
        var channels = _projectSubscribers.GetOrAdd(projectId, _ => new ConcurrentDictionary<Channel<BridgeEvent>, byte>());
        // Önce canlıya kayıt, sonra depo (iş aboneliğindeki gibi).
        channels.TryAdd(channel, 0);
        try
        {
            var last = afterGlobalId;
            var members = new HashSet<Guid>();
            var others = new HashSet<Guid>();
            foreach (var e in await store.ReadProjectEventsAsync(projectId, last, ct))
            {
                members.Add(e.JobId);
                last = e.GlobalId;
                yield return e;
            }
            await foreach (var live in channel.Reader.ReadAllAsync(ct))
            {
                if (live.GlobalId <= last || others.Contains(live.JobId))
                {
                    continue;
                }
                if (!members.Contains(live.JobId))
                {
                    if ((await store.GetAsync(live.JobId, ct))?.ProjectId != projectId)
                    {
                        others.Add(live.JobId);
                        continue;
                    }
                    members.Add(live.JobId);
                }
                foreach (var e in await store.ReadProjectEventsAsync(projectId, last, ct))
                {
                    members.Add(e.JobId);
                    last = e.GlobalId;
                    yield return e;
                }
            }
        }
        finally
        {
            channels.TryRemove(channel, out _);
            channel.Writer.TryComplete();
        }
    }

    /// <summary>Önce depodan afterSeq sonrası, ardından canlı; yineleme ve boşluk yok.</summary>
    public async IAsyncEnumerable<BridgeEvent> SubscribeAsync(Guid jobId, long afterSeq,
        [EnumeratorCancellation] CancellationToken ct)
    {
        var channel = Channel.CreateUnbounded<BridgeEvent>(new UnboundedChannelOptions { SingleReader = true });
        var channels = _subscribers.GetOrAdd(jobId, _ => new ConcurrentDictionary<Channel<BridgeEvent>, byte>());
        // Önce canlıya kayıt, sonra depo: arada yazılan olay ya depodan ya kanaldan gelir.
        channels.TryAdd(channel, 0);
        try
        {
            var last = afterSeq;
            foreach (var e in await store.ReadEventsAsync(jobId, afterSeq, ct))
            {
                last = e.Seq;
                yield return e;
            }
            await foreach (var e in channel.Reader.ReadAllAsync(ct))
            {
                if (e.Seq <= last)
                {
                    continue;
                }
                if (e.Seq > last + 1)
                {
                    // Kanal sıra dışı ya da eksik getirdiyse aradakileri depodan tamamla.
                    foreach (var missing in await store.ReadEventsAsync(jobId, last, ct))
                    {
                        if (missing.Seq >= e.Seq)
                        {
                            break;
                        }
                        last = missing.Seq;
                        yield return missing;
                    }
                }
                last = e.Seq;
                yield return e;
            }
        }
        finally
        {
            channels.TryRemove(channel, out _);
            channel.Writer.TryComplete();
        }
    }
}
