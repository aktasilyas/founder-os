namespace FounderOs.Bridge.Api;

/// <summary>Bir olay dizisini `text/event-stream` olarak yazar; olay gelmezse 15 saniyede bir `: ping`.</summary>
public static class ServerSentEvents
{
    private static readonly TimeSpan PingInterval = TimeSpan.FromSeconds(15);

    /// <summary>`Last-Event-ID` başlığı; yoksa ya da geçersizse 0.</summary>
    public static long LastEventId(HttpContext context) =>
        long.TryParse(context.Request.Headers["Last-Event-ID"].ToString(), out var parsed) && parsed > 0 ? parsed : 0;

    public static async Task WriteAsync<T>(HttpContext context, IAsyncEnumerable<T> source, Func<T, ValueTask<string>> format,
        CancellationToken ct)
    {
        var response = context.Response;
        response.ContentType = "text/event-stream; charset=utf-8";
        response.Headers.CacheControl = "no-cache";
        response.Headers["X-Accel-Buffering"] = "no";
        await response.Body.FlushAsync(ct);

        var events = source.GetAsyncEnumerator(ct);
        Task<bool>? pending = null;
        try
        {
            while (true)
            {
                pending ??= events.MoveNextAsync().AsTask();
                var finished = await Task.WhenAny(pending, Task.Delay(PingInterval, ct));
                if (finished != pending)
                {
                    await response.WriteAsync(": ping\n\n", ct);
                    await response.Body.FlushAsync(ct);
                    continue;
                }
                var hasNext = await pending;
                pending = null;
                if (!hasNext)
                {
                    break;
                }
                await response.WriteAsync(await format(events.Current), ct);
                await response.Body.FlushAsync(ct);
            }
        }
        catch (OperationCanceledException)
        {
            // İstemci bağlantıyı kapattı.
        }
        finally
        {
            if (pending is not null)
            {
                try
                {
                    await pending;
                }
                catch (OperationCanceledException)
                {
                }
            }
            await events.DisposeAsync();
        }
    }
}
