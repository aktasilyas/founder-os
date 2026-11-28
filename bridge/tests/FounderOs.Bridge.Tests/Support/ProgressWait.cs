namespace FounderOs.Bridge.Tests.Support;

/// <summary>
/// Uzun zincir testlerinde ilerlemeye bağlı bekleme. Sabit son süre yük altında (aynı makinede eşzamanlı test koşuları)
/// yetmiyordu. Gözlenen durum (<c>progress</c>) her değiştiğinde ilerlemesiz süre yeniden başlar; toplam süre yine sınırlıdır.
/// </summary>
public static class ProgressWait
{
    /// <summary>Gözlenen durum değişmeden geçebilecek en uzun süre.</summary>
    public static readonly TimeSpan Stall = TimeSpan.FromSeconds(20);

    /// <summary>İlerleme sürse de aşılamayan üst sınır.</summary>
    public static readonly TimeSpan Total = TimeSpan.FromSeconds(120);

    /// <summary>
    /// <paramref name="read"/> sonucu <paramref name="done"/> olana dek 20 ms arayla okur. Süre dolarsa son okumayla
    /// <paramref name="failure"/> iletisini veren başarısız bir doğrulama atar.
    /// </summary>
    public static async Task<T> UntilAsync<T>(
        Func<Task<T>> read,
        Func<T, bool> done,
        Func<T, string> progress,
        Func<T, string> failure)
    {
        var started = DateTime.UtcNow;
        var lastProgressAt = started;
        string? last = null;
        while (true)
        {
            var value = await read();
            if (done(value))
            {
                return value;
            }
            var now = DateTime.UtcNow;
            var current = progress(value);
            if (current != last)
            {
                last = current;
                lastProgressAt = now;
            }
            Assert.True(now - lastProgressAt < Stall && now - started < Total, failure(value));
            await Task.Delay(20);
        }
    }
}
