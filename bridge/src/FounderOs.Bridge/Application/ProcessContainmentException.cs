namespace FounderOs.Bridge.Application;

/// <summary>
/// Çocuk süreç köprünün Job Object'ine eklenemedi (ileti sürecin durdurulup durdurulamadığını söyler; asıl hata
/// <c>InnerException</c>'dadır) ya da köprü kapsanmadığı için süreç hiç başlatılmadı.
/// </summary>
public sealed class ProcessContainmentException : Exception
{
    public ProcessContainmentException(string message) : base(message)
    {
    }

    public ProcessContainmentException(string message, Exception inner) : base(message, inner)
    {
    }
}
