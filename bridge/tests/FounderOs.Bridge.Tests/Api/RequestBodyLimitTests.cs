using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.DependencyInjection;

namespace FounderOs.Bridge.Tests.Api;

public sealed class RequestBodyLimitTests : IDisposable
{
    private const int LimitBytes = 262144;
    private const string ProjectId = "govde-siniri";
    private readonly BridgeFactory _factory = new() { Git = new FakeGitClient() };

    public void Dispose() => _factory.Dispose();

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task Oversized_project_body_is_rejected_without_creating_a_project(bool authorized)
    {
        using var reader = _factory.CreateAuthorizedClient();
        using var anonymous = _factory.CreateClient();
        var client = authorized ? reader : anonymous;
        using var body = PaddedJson(JsonSerializer.Serialize(new { id = ProjectId, name = "Proje", idea = "Fikir" }), LimitBytes + 1);

        using var response = await client.PostAsync("/api/projects", body);

        await AssertTooLarge(response);
        using var project = await reader.GetAsync($"/api/projects/{ProjectId}");
        Assert.Equal(HttpStatusCode.NotFound, project.StatusCode);
        Assert.False(Directory.Exists(Path.Combine(_factory.Settings["Bridge:ProjectsRoot"]!, ProjectId)));
    }

    [Fact]
    public async Task Oversized_pairing_body_is_rejected_without_a_token()
    {
        using var client = _factory.CreateClient();
        using var body = PaddedJson("""{"code":"yanlış"}""", LimitBytes + 1);

        using var response = await client.PostAsync("/api/pair", body);

        await AssertTooLarge(response);
    }

    [Fact]
    public async Task Body_at_the_byte_limit_reaches_the_endpoint()
    {
        using var client = _factory.CreateClient();
        var code = _factory.Services.GetRequiredService<PairingService>().CurrentCode;
        using var body = PaddedJson(JsonSerializer.Serialize(new { code }), LimitBytes);

        using var response = await client.PostAsync("/api/pair", body);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task Project_with_an_8000_character_turkish_idea_is_created()
    {
        using var client = _factory.CreateAuthorizedClient();

        using var response = await client.PostAsJsonAsync("/api/projects", new { id = ProjectId, name = "Proje", idea = new string('ğ', 8000) });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
    }

    [Fact]
    public async Task Normal_sized_project_request_without_a_token_is_unauthorized()
    {
        using var client = _factory.CreateClient();
        using var body = PaddedJson("{}", 2);

        using var response = await client.PostAsync("/api/projects", body);

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    private static StringContent PaddedJson(string json, int byteLength)
    {
        var padding = byteLength - Encoding.UTF8.GetByteCount(json);
        var content = new StringContent(json + new string(' ', padding), Encoding.UTF8, "application/json");
        content.Headers.ContentLength = byteLength;
        return content;
    }

    private static async Task AssertTooLarge(HttpResponseMessage response)
    {
        Assert.Equal(HttpStatusCode.RequestEntityTooLarge, response.StatusCode);
        Assert.Equal("application/json", response.Content.Headers.ContentType?.MediaType);
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        var error = Assert.Single(json.RootElement.EnumerateObject());
        Assert.Equal("error", error.Name);
        Assert.Equal("İstek gövdesi çok büyük.", error.Value.GetString());
    }
}
