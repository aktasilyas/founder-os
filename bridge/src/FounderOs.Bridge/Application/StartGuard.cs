namespace FounderOs.Bridge.Application;

/// <summary>
/// Gözetimsiz bayrağıyla başlatmayı reddeder. Güvenlik sınırı değildir: bayraksız gözetimsiz başlatmayı yakalamaz, N1 açık kalır.
/// </summary>
internal static class StartGuard
{
    private const string Flag = "--gozetimsiz";
    private const string Key = $"{BridgeOptions.SectionName}:Unattended";

    internal const string Refused = "Köprü gözetimsiz başlatılamaz, servis açılmadı.";

    /// <summary>Her kaynak ayrı okunur; bir kaynaktaki `false` ötekindeki bayrağı geçersiz kılmaz. `false` dışındaki her değer bayraktır.</summary>
    public static bool IsUnattended(IEnumerable<string> args, IConfigurationRoot configuration) =>
        args.Any(IsFlag)
        || configuration.Providers.Any(p =>
            p.TryGet(Key, out var value) && !string.Equals(value, "false", StringComparison.OrdinalIgnoreCase));

    /// <summary>Ret metnini yazar ve çıkış kodunu döner; metin yazılamasa da kod 1'dir.</summary>
    public static int Refuse(Func<TextWriter> openError)
    {
        try
        {
            openError().WriteLine(Refused);
        }
        catch (Exception)
        {
            // Ret, metnin yazılmasına bağlı değildir.
        }
        return 1;
    }

    private static bool IsFlag(string arg) =>
        arg.Equals(Flag, StringComparison.OrdinalIgnoreCase)
        || arg.StartsWith(Flag + "=", StringComparison.OrdinalIgnoreCase);
}
