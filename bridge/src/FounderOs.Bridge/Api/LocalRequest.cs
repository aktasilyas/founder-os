using System.Net;

namespace FounderOs.Bridge.Api;

/// <summary>Bağlantının bu bilgisayardan gelip gelmediğine bakar. Kimlik doğrulaması değildir; yalnız bağlantı adresini okur.</summary>
public static class LocalRequest
{
    /// <summary>remote null ise, loopback ise ya da local'e eşitse true. IPv4-eşlemeli IPv6 önce IPv4'e çevrilir.</summary>
    public static bool IsLocal(IPAddress? remote, IPAddress? local)
    {
        if (remote is null || local is null)
        {
            return true;
        }
        var from = Normalize(remote);
        return IPAddress.IsLoopback(from) || from.Equals(Normalize(local));
    }

    private static IPAddress Normalize(IPAddress address) => address.IsIPv4MappedToIPv6 ? address.MapToIPv4() : address;
}
