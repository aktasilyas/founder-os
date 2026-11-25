using System.Security.Cryptography;
using System.Text;
using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Api;

/// <summary>`/api/health` ve `/api/pair` dışındaki her istekte `Authorization: Bearer &lt;Bridge__Token&gt;` ister; yoksa 401, gövdesiz.</summary>
public sealed class BearerTokenMiddleware(RequestDelegate next, BridgeOptions options)
{
    private const string Prefix = "Bearer ";
    private readonly byte[] _expectedHash = SHA256.HashData(Encoding.UTF8.GetBytes(options.Token));

    public async Task InvokeAsync(HttpContext context)
    {
        if (IsOpenPath(context.Request.Path) || IsAuthorized(context))
        {
            await next(context);
            return;
        }
        context.Response.StatusCode = StatusCodes.Status401Unauthorized;
    }

    // Eşleştirme ucu belirteçsizdir: belirteci veren odur; koruması kodun kendisidir (10 dakika, tek kullanım, 5 deneme).
    private static bool IsOpenPath(PathString path) =>
        path.Equals("/api/health", StringComparison.OrdinalIgnoreCase) || path.Equals("/api/pair", StringComparison.OrdinalIgnoreCase);

    private bool IsAuthorized(HttpContext context)
    {
        var header = context.Request.Headers.Authorization.ToString();
        if (!header.StartsWith(Prefix, StringComparison.Ordinal))
        {
            return false;
        }
        // İki tarafın özeti karşılaştırılır: uzunluk ve içerik sabit zamanda.
        var candidate = SHA256.HashData(Encoding.UTF8.GetBytes(header[Prefix.Length..].Trim()));
        return CryptographicOperations.FixedTimeEquals(candidate, _expectedHash);
    }
}
