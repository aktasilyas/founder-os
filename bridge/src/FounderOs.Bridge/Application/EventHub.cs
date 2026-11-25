using System.Collections.Concurrent;
using System.Runtime.CompilerServices;
using System.Threading.Channels;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Application;

/// <summary>Yazılmış olayları canlı abonelere dağıtır. Olayı yayınlamadan önce depoya yazmak çağıranın işidir.</summary>
public sealed class EventHub(IJobStore store)
{
    private readonly ConcurrentDictionary<Guid, ConcurrentDictionary<Channel<BridgeEvent>, byte>> _subscribers = new();

    public void Publish(BridgeEvent e)
    {
        if (!_subscribers.TryGetValue(e.JobId, out var channels))
        {
            return;
        }
        foreach (var channel in channels.Keys)
        {
            channel.Writer.TryWrite(e);
        }
    }

    public int SubscriberCount(Guid jobId) => _subscribers.TryGetValue(jobId, out var c) ? c.Count : 0;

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
