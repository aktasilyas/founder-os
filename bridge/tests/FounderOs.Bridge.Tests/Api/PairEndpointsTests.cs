using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.DependencyInjection;

namespace FounderOs.Bridge.Tests.Api;

public sealed class PairEndpointsTests : IDisposable
{
    private readonly BridgeFactory _factory = new();

    public void Dispose() => _factory.Dispose();

    private string Code => _factory.Services.GetRequiredService<PairingService>().CurrentCode;

    [Fact]
    public async Task Right_code_returns_token_without_authorization_and_then_is_spent()
    {
        var client = _factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/pair", new { code = Code });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement;
        Assert.Equal(BridgeFactory.Token, body.GetProperty("token").GetString());

        var again = await client.PostAsJsonAsync("/api/pair", new { code = Code });
        Assert.Equal(HttpStatusCode.Forbidden, again.StatusCode);
    }

    [Fact]
    public async Task Wrong_code_is_403_with_message_and_no_token()
    {
        var client = _factory.CreateClient();
        var response = await client.PostAsJsonAsync("/api/pair", new { code = "abc" });
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        var text = await response.Content.ReadAsStringAsync();
        Assert.Equal("Kod yanlış ya da süresi dolmuş.", JsonDocument.Parse(text).RootElement.GetProperty("error").GetString());
        Assert.DoesNotContain(BridgeFactory.Token, text);
    }

    [Fact]
    public async Task Missing_body_is_403()
    {
        var client = _factory.CreateClient();
        var response = await client.PostAsync("/api/pair", new StringContent("", System.Text.Encoding.UTF8, "application/json"));
        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task Five_wrong_attempts_lock_out_the_right_code()
    {
        var client = _factory.CreateClient();
        var right = Code;
        var wrong = right == "000000" ? "111111" : "000000";
        for (var i = 0; i < 5; i++)
        {
            Assert.Equal(HttpStatusCode.Forbidden, (await client.PostAsJsonAsync("/api/pair", new { code = wrong })).StatusCode);
        }
        Assert.Equal(HttpStatusCode.Forbidden, (await client.PostAsJsonAsync("/api/pair", new { code = right })).StatusCode);
    }

    [Fact]
    public async Task Other_endpoints_still_require_the_token()
    {
        var client = _factory.CreateClient();
        Assert.Equal(HttpStatusCode.Unauthorized, (await client.GetAsync("/api/projects")).StatusCode);
    }
}
