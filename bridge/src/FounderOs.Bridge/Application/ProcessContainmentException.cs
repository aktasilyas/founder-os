namespace FounderOs.Bridge.Application;

/// <summary>
/// Çocuk süreç köprünün Job Object'ine eklenemedi (ileti sürecin durdurulup durdurulamadığını söyler; asıl hata
/// <c>InnerException</c>'dadır) ya da köprü kapsanmadığı için süreç hiç başlatılmadı; ya da biten koşunun süreçleri
/// durdurulamadı.
/// </summary>
public sealed class ProcessContainmentException : Exception
{
    /// <summary>
    /// True ise başlatılan ağaçtan yaşayan süreç kalmış olabilir: proje klasörüne hâlâ yazılabilir, bu yüzden git adımı atılmaz.
    /// </summary>
    public bool MayStillRun { get; init; }

    public ProcessContainmentException(string message) : base(message)
    {
    }

    public ProcessContainmentException(string message, Exception inner) : base(message, inner)
    {
    }
}
