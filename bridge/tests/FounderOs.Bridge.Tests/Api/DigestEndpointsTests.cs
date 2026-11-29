using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Api;

public sealed class DigestEndpointsTests : IDisposable
{
    private readonly BridgeFactory _factory = new();

    public void Dispose() => _factory.Dispose();

    private static async Task<JsonElement> Json(HttpResponseMessage r) => JsonDocument.Parse(await r.Content.ReadAsStringAsync()).RootElement;

    [Fact]
    public async Task Empty_bridge_returns_the_contract_shape_and_a_single_quiet_line()
    {
        using var client = _factory.CreateAuthorizedClient();
        var before = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

        var r = await client.GetAsync("/api/digest");

        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var json = await Json(r);
        Assert.Equal(["since", "until", "done", "waitingGate", "failed", "activeProjects", "goals", "lines"],
            json.EnumerateObject().Select(p => p.Name));
        var until = json.GetProperty("until").GetInt64();
        Assert.InRange(until, before, DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
        Assert.Equal(until - (long)TimeSpan.FromHours(24).TotalMilliseconds, json.GetProperty("since").GetInt64());
        foreach (var name in new[] { "done", "waitingGate", "failed", "activeProjects" })
        {
            Assert.Equal(0, json.GetProperty(name).GetInt32());
        }
        var goals = json.GetProperty("goals");
        Assert.Equal(["day", "week", "month", "quarter"], goals.EnumerateObject().Select(p => p.Name));
        Assert.All(goals.EnumerateObject(), p => Assert.Equal(0, p.Value.GetInt32()));
        Assert.Equal(["Son 24 saatte hareket yok."], json.GetProperty("lines").EnumerateArray().Select(l => l.GetString()));
    }

    [Fact]
    public async Task Counts_active_goals_by_horizon()
    {
        // İş sayımları (pencere sınırları dahil) depo testlerindedir (SqliteJobStoreDigestTests): burada iş açmak arka plandaki işçiyle yarışır.
        using var client = _factory.CreateAuthorizedClient();
        foreach (var (title, horizon) in new[] { ("g1", "day"), ("g2", "day"), ("ç1", "quarter") })
        {
            Assert.Equal(HttpStatusCode.Created, (await client.PostAsJsonAsync("/api/goals", new { title, horizon })).StatusCode);
        }

        var json = await Json(await client.GetAsync("/api/digest"));

        var goals = json.GetProperty("goals");
        Assert.Equal([2, 0, 0, 1], goals.EnumerateObject().Select(p => p.Value.GetInt32()));
        Assert.Equal(["Etkin hedefler: 2 günlük, 1 üç aylık."], json.GetProperty("lines").EnumerateArray().Select(l => l.GetString()));
    }

    [Fact]
    public async Task Without_token_returns_401()
    {
        using var client = _factory.CreateClient();

        var r = await client.GetAsync("/api/digest");

        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
    }
}
