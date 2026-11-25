using System.Threading.Channels;

namespace FounderOs.Bridge.Application;

/// <summary>Tek yuvalı iş kuyruğu; o an koşan işin iptalini de taşır.</summary>
public sealed class JobQueue
{
    private readonly Channel<Guid> _channel = Channel.CreateUnbounded<Guid>(new UnboundedChannelOptions { SingleReader = true });
    private readonly object _lock = new();
    private Guid? _currentId;
    private CancellationTokenSource? _currentCts;

    public void Enqueue(Guid id) => _channel.Writer.TryWrite(id);

    /// <summary>İş şu an koşuyorsa (ya da başlamak üzereyse) iptal eder.</summary>
    public bool TryCancel(Guid id)
    {
        lock (_lock)
        {
            if (_currentId != id || _currentCts is null || _currentCts.IsCancellationRequested)
            {
                return false;
            }
            _currentCts.Cancel();
            return true;
        }
    }

    internal ValueTask<Guid> DequeueAsync(CancellationToken ct) => _channel.Reader.ReadAsync(ct);

    internal CancellationToken BeginRun(Guid id, CancellationToken stopping)
    {
        lock (_lock)
        {
            _currentCts?.Dispose();
            _currentCts = CancellationTokenSource.CreateLinkedTokenSource(stopping);
            _currentId = id;
            return _currentCts.Token;
        }
    }

    internal void EndRun(Guid id)
    {
        lock (_lock)
        {
            if (_currentId != id)
            {
                return;
            }
            _currentCts?.Dispose();
            _currentCts = null;
            _currentId = null;
        }
    }
}
