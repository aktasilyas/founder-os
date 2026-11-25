namespace FounderOs.Bridge.Application;

/// <summary>İşin hata metinleri. Ham hata <see cref="Describe"/> içinden geçer; tanınan durumlar kullanıcıya ne yapacağını söyler.</summary>
public static class FailureMessages
{
    public const string LoginExpired = "Bilgisayarda Claude girişi düşmüş. `claude auth login` ile yeniden giriş gerekli.";
    public const string NoChanges = "Geliştirici hiçbir değişiklik yapmadı.";

    private static readonly string[] LoginMarkers = ["Failed to authenticate", "OAuth"];

    /// <summary>"Failed to authenticate" ya da "OAuth" içeriyorsa <see cref="LoginExpired"/> + "\n" + ham ileti; değilse ham ileti.</summary>
    public static string Describe(string rawError)
    {
        if (rawError.StartsWith(LoginExpired, StringComparison.Ordinal))
        {
            return rawError;
        }
        return LoginMarkers.Any(m => rawError.Contains(m, StringComparison.OrdinalIgnoreCase))
            ? LoginExpired + "\n" + rawError
            : rawError;
    }
}
