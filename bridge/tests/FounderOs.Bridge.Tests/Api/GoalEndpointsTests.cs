using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Api;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Api;

public sealed class GoalEndpointsTests : IDisposable
{
    private readonly BridgeFactory _factory = new();

    public void Dispose() => _factory.Dispose();

    private static async Task<JsonElement> Json(HttpResponseMessage r) => JsonDocument.Parse(await r.Content.ReadAsStringAsync()).RootElement;

    private static Task<HttpResponseMessage> Add(HttpClient client, object body) => client.PostAsJsonAsync("/api/goals", body);

    private static async Task AssertError(HttpResponseMessage r, HttpStatusCode status, string message)
    {
        Assert.Equal(status, r.StatusCode);
        var json = await Json(r);
        Assert.Equal(message, json.GetProperty("error").GetString());
        Assert.Single(json.EnumerateObject());
    }

    [Fact]
    public async Task Post_creates_a_goal_with_the_contract_shape()
    {
        using var client = _factory.CreateAuthorizedClient();
        var before = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

        var r = await Add(client, new { title = "  İlk 10 kullanıcıya ulaş ", horizon = "quarter" });

        Assert.Equal(HttpStatusCode.Created, r.StatusCode);
        var goal = await Json(r);
        Assert.Equal(["id", "title", "horizon", "createdAt", "archivedAt"], goal.EnumerateObject().Select(p => p.Name));
        Assert.True(Guid.TryParse(goal.GetProperty("id").GetString(), out _));
        Assert.Equal("İlk 10 kullanıcıya ulaş", goal.GetProperty("title").GetString());
        Assert.Equal("quarter", goal.GetProperty("horizon").GetString());
        Assert.Equal(JsonValueKind.Number, goal.GetProperty("createdAt").ValueKind);
        Assert.InRange(goal.GetProperty("createdAt").GetInt64(), before, DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
        Assert.Equal(JsonValueKind.Null, goal.GetProperty("archivedAt").ValueKind);
    }

    [Fact]
    public async Task Get_lists_active_goals_by_horizon_then_creation()
    {
        using var client = _factory.CreateAuthorizedClient();
        foreach (var (title, horizon) in new[] { ("ç1", "quarter"), ("a1", "month"), ("g1", "day"), ("h1", "week"), ("g2", "day"), ("ç2", "quarter") })
        {
            Assert.Equal(HttpStatusCode.Created, (await Add(client, new { title, horizon })).StatusCode);
        }

        var r = await client.GetAsync("/api/goals");

        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var json = await Json(r);
        Assert.Equal(["goals"], json.EnumerateObject().Select(p => p.Name));
        var goals = json.GetProperty("goals").EnumerateArray().ToList();
        Assert.Equal(["g1", "g2", "h1", "a1", "ç1", "ç2"], goals.Select(g => g.GetProperty("title").GetString()));
        Assert.Equal(["day", "day", "week", "month", "quarter", "quarter"], goals.Select(g => g.GetProperty("horizon").GetString()));
    }

    [Fact]
    public async Task Get_with_no_goals_returns_an_empty_list()
    {
        using var client = _factory.CreateAuthorizedClient();

        var json = await Json(await client.GetAsync("/api/goals"));

        Assert.Empty(json.GetProperty("goals").EnumerateArray());
    }

    public static TheoryData<string, string> BadBodies => new()
    {
        { """{"title":"","horizon":"day"}""", ApiMessages.EmptyGoalTitle },
        { """{"title":"   ","horizon":"day"}""", ApiMessages.EmptyGoalTitle },
        { """{"horizon":"day"}""", ApiMessages.EmptyGoalTitle },
        { $$"""{"title":"{{new string('x', 121)}}","horizon":"day"}""", ApiMessages.GoalTitleTooLong },
        { """{"title":"Hedef","horizon":"year"}""", ApiMessages.InvalidGoalHorizon },
        { """{"title":"Hedef","horizon":"Day"}""", ApiMessages.InvalidGoalHorizon },
        { """{"title":"Hedef"}""", ApiMessages.InvalidGoalHorizon },
        { "null", ApiMessages.EmptyBody },
    };

    [Theory]
    [MemberData(nameof(BadBodies))]
    public async Task Invalid_title_or_horizon_is_400_with_a_turkish_error(string body, string message)
    {
        using var client = _factory.CreateAuthorizedClient();

        var r = await client.PostAsync("/api/goals", new StringContent(body, System.Text.Encoding.UTF8, "application/json"));

        await AssertError(r, HttpStatusCode.BadRequest, message);
        Assert.Empty((await Json(await client.GetAsync("/api/goals"))).GetProperty("goals").EnumerateArray());
    }

    [Fact]
    public async Task Title_of_120_characters_after_trimming_is_accepted()
    {
        using var client = _factory.CreateAuthorizedClient();

        var r = await Add(client, new { title = " " + new string('ğ', 120) + " ", horizon = "day" });

        Assert.Equal(HttpStatusCode.Created, r.StatusCode);
    }

    [Fact]
    public async Task Fourth_active_goal_in_a_horizon_is_409()
    {
        using var client = _factory.CreateAuthorizedClient();
        for (var i = 1; i <= 3; i++)
        {
            Assert.Equal(HttpStatusCode.Created, (await Add(client, new { title = $"hafta {i}", horizon = "week" })).StatusCode);
        }

        await AssertError(await Add(client, new { title = "hafta 4", horizon = "week" }), HttpStatusCode.Conflict, ApiMessages.GoalLimitReached);
        Assert.Equal(HttpStatusCode.Created, (await Add(client, new { title = "gün 1", horizon = "day" })).StatusCode);
    }

    [Fact]
    public async Task Concurrent_posts_to_one_horizon_create_at_most_three()
    {
        using var client = _factory.CreateAuthorizedClient();

        var responses = await Task.WhenAll(Enumerable.Range(0, 8).Select(i => Add(client, new { title = $"ay {i}", horizon = "month" })));

        Assert.Equal(3, responses.Count(r => r.StatusCode == HttpStatusCode.Created));
        Assert.Equal(5, responses.Count(r => r.StatusCode == HttpStatusCode.Conflict));
        Assert.Equal(3, (await Json(await client.GetAsync("/api/goals"))).GetProperty("goals").GetArrayLength());
    }

    [Fact]
    public async Task Archive_returns_the_goal_with_archived_at_and_hides_it_and_frees_room()
    {
        using var client = _factory.CreateAuthorizedClient();
        var ids = new List<string>();
        for (var i = 1; i <= 3; i++)
        {
            ids.Add((await Json(await Add(client, new { title = $"gün {i}", horizon = "day" }))).GetProperty("id").GetString()!);
        }

        var r = await client.PostAsync($"/api/goals/{ids[0]}/archive", null);

        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var archived = await Json(r);
        Assert.Equal(ids[0], archived.GetProperty("id").GetString());
        Assert.Equal("gün 1", archived.GetProperty("title").GetString());
        Assert.Equal("day", archived.GetProperty("horizon").GetString());
        Assert.Equal(JsonValueKind.Number, archived.GetProperty("archivedAt").ValueKind);
        Assert.True(archived.GetProperty("archivedAt").GetInt64() >= archived.GetProperty("createdAt").GetInt64());
        var list = (await Json(await client.GetAsync("/api/goals"))).GetProperty("goals").EnumerateArray();
        Assert.Equal([ids[1], ids[2]], list.Select(g => g.GetProperty("id").GetString()));
        Assert.Equal(HttpStatusCode.Created, (await Add(client, new { title = "gün 4", horizon = "day" })).StatusCode);
    }

    [Fact]
    public async Task Second_archive_returns_the_same_response()
    {
        using var client = _factory.CreateAuthorizedClient();
        var id = (await Json(await Add(client, new { title = "Tek", horizon = "week" }))).GetProperty("id").GetString();

        var first = await client.PostAsync($"/api/goals/{id}/archive", null);
        await Task.Delay(5);
        var second = await client.PostAsync($"/api/goals/{id}/archive", null);

        Assert.Equal(HttpStatusCode.OK, second.StatusCode);
        Assert.Equal(await first.Content.ReadAsStringAsync(), await second.Content.ReadAsStringAsync());
    }

    [Theory]
    [InlineData("3f2b8c1e-0000-4000-8000-000000000000")]
    [InlineData("yok")]
    public async Task Archive_of_unknown_goal_is_404(string id)
    {
        using var client = _factory.CreateAuthorizedClient();

        await AssertError(await client.PostAsync($"/api/goals/{id}/archive", null), HttpStatusCode.NotFound, ApiMessages.GoalNotFound);
    }

    [Theory]
    [InlineData("GET", "/api/goals")]
    [InlineData("POST", "/api/goals")]
    [InlineData("POST", "/api/goals/3f2b8c1e-0000-4000-8000-000000000000/archive")]
    public async Task Goal_endpoints_need_the_token(string method, string path)
    {
        using var client = _factory.CreateClient();
        using var request = new HttpRequestMessage(new HttpMethod(method), path);
        if (method == "POST")
        {
            request.Content = JsonContent.Create(new { title = "Hedef", horizon = "day" });
        }

        var r = await client.SendAsync(request);

        Assert.Equal(HttpStatusCode.Unauthorized, r.StatusCode);
        Assert.Empty(await r.Content.ReadAsStringAsync());
    }
}
