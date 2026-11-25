using System.Security.Cryptography;
using System.Text;

namespace FounderOs.Bridge.Application;

/// <summary>
/// Telefon eşleştirmesi: köprü açılışında bir kereliğine 6 haneli kod üretilir (10 dakika geçerli, tek kullanımlık);
/// doğru kod belirteci verir. 5 yanlış denemeden sonra kod geçersizleşir; yeni kod yalnız köprü yeniden başlatılınca üretilir.
/// Kod ve belirteç günlüğe yazılmaz; kod yalnız açılışta konsola basılır.
/// </summary>
public sealed class PairingService
{
    public const int Digits = 6;
    public const int MaxWrongAttempts = 5;
    public static readonly TimeSpan Validity = TimeSpan.FromMinutes(10);

    private readonly object _gate = new();
    private readonly IClock _clock;
    private readonly string _token;
    private readonly byte[] _codeHash;
    private readonly DateTimeOffset _expiresAt;
    private int _wrongAttempts;
    private bool _spent;

    public PairingService(IClock clock, string token, Func<string>? codeFactory = null)
    {
        _clock = clock;
        _token = token;
        CurrentCode = (codeFactory ?? RandomCode)();
        _codeHash = SHA256.HashData(Encoding.UTF8.GetBytes(CurrentCode));
        _expiresAt = clock.UtcNow + Validity;
    }

    public string CurrentCode { get; }

    /// <summary>Doğruysa belirteci döner ve kodu tüketir; yanlış, süresi dolmuş, tükenmiş ya da kilitlenmiş kodda null.</summary>
    public string? Redeem(string? code)
    {
        lock (_gate)
        {
            if (_spent || _wrongAttempts >= MaxWrongAttempts || _clock.UtcNow > _expiresAt)
            {
                return null;
            }
            // İki tarafın özeti karşılaştırılır: uzunluk ve içerik sabit zamanda.
            var candidate = SHA256.HashData(Encoding.UTF8.GetBytes(code ?? ""));
            if (!CryptographicOperations.FixedTimeEquals(candidate, _codeHash))
            {
                _wrongAttempts++;
                return null;
            }
            _spent = true;
            return _token;
        }
    }

    private static string RandomCode() => RandomNumberGenerator.GetInt32(0, 1_000_000).ToString("D" + Digits);
}
