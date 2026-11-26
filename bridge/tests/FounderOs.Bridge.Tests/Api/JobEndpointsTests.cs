using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Api;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.DependencyInjection;

namespace FounderOs.Bridge.Tests.Api;

public sealed class JobEndpointsTests : IDisposable
{
    private readonly BridgeFactory _factory = new();

    public void Dispose() => _factory.Dispose();

    /// <summary>İş artık yalnız proje üzerinden doğar: proje oluşturma ilk (research) işi açar.</summary>
    private static object NewProject(string idea = "Serbest çalışanlar için fatura takibi", string id = "not-defteri") =>
        new { id, name = "Not Defteri", idea };

    private static async Task<JsonElement> Json(HttpResponseMessage response) =>
        JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement.Clone();

    private static async Task<string> Error(HttpResponseMessage response) => (await Json(response)).GetProperty("error").GetString()!;

    private async Task<Guid> CreateJob(HttpClient client)
    {
        var response = await client.PostAsJsonAsync("/api/projects", NewProject());
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return (await Json(response)).GetProperty("jobs")[0].GetProperty("id").GetGuid();
    }

    /// <summary>Araştırma bitince zincirin açtığı kapsam işi kapsam kapısına gelene dek bekler; onun kimliğini döner.</summary>
    private static async Task<Guid> WaitForScopeGate(HttpClient client, string projectId = "not-defteri")
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (true)
        {
            var jobs = await Json(await client.GetAsync($"/api/jobs?projectId={projectId}"));
            foreach (var job in jobs.EnumerateArray())
            {
                if (job.GetProperty("stage").GetString() == "scope" && job.GetProperty("status").GetString() == "waitingGate")
                {
                    return job.GetProperty("id").GetGuid();
                }
            }
            Assert.True(DateTime.UtcNow < deadline, "Kapsam kapısına gelinmedi.");
            await Task.Delay(20);
        }
    }

    private static async Task<string> GetStatus(HttpClient client, Guid id) =>
        (await Json(await client.GetAsync($"/api/jobs/{id}"))).GetProperty("status").GetString()!;

    private static async Task WaitForStatus(HttpClient client, Guid id, string status)
    {
        var deadline = DateTime.UtcNow.AddSeconds(10);
        while (await GetStatus(client, id) != status)
        {
            Assert.True(DateTime.UtcNow < deadline, $"Durum {status} olmadı.");
            await Task.Delay(20);
        }
    }

    /// <summary>SSE akışını okur; <paramref name="until"/> doğru dönen kayda dek kayıtları toplar.</summary>
    private static async Task<List<(long Id, string Event, JsonElement Data)>> ReadEvents(
        HttpClient client, Guid id, Func<(long Id, string Event, JsonElement Data), bool> until, long? lastEventId = null)
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(10));
        using var request = new HttpRequestMessage(HttpMethod.Get, $"/api/jobs/{id}/events");
        if (lastEventId is not null)
        {
            request.Headers.Add("Last-Event-ID", lastEventId.ToString());
        }
        using var response = await client.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, cts.Token);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("text/event-stream", response.Content.Headers.ContentType?.MediaType);
        using var reader = new StreamReader(await response.Content.ReadAsStreamAsync(cts.Token));
        var records = new List<(long, string, JsonElement)>();
        long recordId = 0;
        string recordEvent = "";
        while (await reader.ReadLineAsync(cts.Token) is { } line)
        {
            if (line.StartsWith("id: "))
            {
                recordId = long.Parse(line[4..]);
            }
            else if (line.StartsWith("event: "))
            {
                recordEvent = line[7..];
            }
            else if (line.StartsWith("data: "))
            {
                var record = (recordId, recordEvent, JsonDocument.Parse(line[6..]).RootElement.Clone());
                records.Add(record);
                if (until(record))
                {
                    break;
                }
            }
        }
        return records;
    }

    [Fact]
    public async Task Health_needs_no_token()
    {
        var response = await _factory.CreateClient().GetAsync("/api/health");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var body = await Json(response);
        Assert.Equal("ok", body.GetProperty("status").GetString());
        Assert.Equal(2, body.GetProperty("activeProjectLimit").GetInt32());
    }

    [Fact]
    public async Task Missing_or_wrong_token_is_401_without_body()
    {
        var anonymous = _factory.CreateClient();
        var wrong = _factory.CreateClient();
        wrong.DefaultRequestHeaders.Authorization = new("Bearer", BridgeFactory.Token + "x");

        var r1 = await anonymous.PostAsJsonAsync("/api/projects", NewProject());
        var r2 = await wrong.GetAsync("/api/jobs");

        Assert.Equal(HttpStatusCode.Unauthorized, r1.StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, r2.StatusCode);
        Assert.Equal("", await r1.Content.ReadAsStringAsync());
    }

    [Theory]
    [InlineData("../x", "Ad", "fikir", "Proje kimliği geçersiz.")]
    [InlineData("not-defteri", "Ad", "   ", "Fikir metni boş olamaz.")]
    [InlineData("not-defteri", "", "fikir", "Proje adı boş olamaz.")]
    public async Task Invalid_requests_are_400_with_turkish_message(string id, string name, string idea, string message)
    {
        var response = await _factory.CreateAuthorizedClient().PostAsJsonAsync("/api/projects", new { id, name, idea });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal(message, await Error(response));
    }

    [Fact]
    public async Task Input_over_8000_characters_is_400()
    {
        var client = _factory.CreateAuthorizedClient();

        var tooLong = await client.PostAsJsonAsync("/api/projects", NewProject(new string('ş', 8001)));
        var justRight = await client.PostAsJsonAsync("/api/projects", NewProject(new string('ş', 8000)));

        Assert.Equal(HttpStatusCode.BadRequest, tooLong.StatusCode);
        Assert.Equal("Fikir metni en çok 8000 karakter olabilir.", await Error(tooLong));
        Assert.Equal(HttpStatusCode.Created, justRight.StatusCode);
    }

    [Fact]
    public async Task Research_is_done_then_scope_waits_at_gate_and_approval_is_final()
    {
        var client = _factory.CreateAuthorizedClient();
        var research = await CreateJob(client);

        var researchEvents = await ReadEvents(client, research, r => r.Data.GetProperty("text").GetString() == "Araştırma tamamlandı.");
        var researchJob = await Json(await client.GetAsync($"/api/jobs/{research}"));
        Assert.Equal("done", researchJob.GetProperty("status").GetString());
        Assert.Equal("research", researchJob.GetProperty("stage").GetString());
        Assert.False(string.IsNullOrEmpty(researchJob.GetProperty("result").GetString()));
        Assert.DoesNotContain(researchEvents, e => e.Event == "gate");
        Assert.Contains(researchEvents, e => e.Event == "message" && e.Data.GetProperty("agent").GetString() == "arastirmaci"
            && e.Data.GetProperty("text").GetString()!.Contains("Ankara"));

        var id = await WaitForScopeGate(client);
        var events = await ReadEvents(client, id, r => r.Event == "gate");
        var job = await Json(await client.GetAsync($"/api/jobs/{id}"));

        Assert.Equal("waitingGate", job.GetProperty("status").GetString());
        Assert.Equal("scope", job.GetProperty("stage").GetString());
        Assert.False(string.IsNullOrEmpty(job.GetProperty("result").GetString()));
        Assert.Equal(Enumerable.Range(1, events.Count).Select(i => (long)i), events.Select(e => e.Id));
        var gate = events[^1].Data;
        Assert.Equal(id, gate.GetProperty("jobId").GetGuid());
        Assert.Equal("gate", gate.GetProperty("type").GetString());
        Assert.Equal("kapsam", gate.GetProperty("text").GetString());
        Assert.Equal("kopru", gate.GetProperty("agent").GetString());
        Assert.Contains(events, e => e.Event == "message" && e.Data.GetProperty("agent").GetString() == "sef");

        var approve = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = true, note = "devam" });
        Assert.Equal(HttpStatusCode.OK, approve.StatusCode);
        Assert.Equal("approved", (await Json(approve)).GetProperty("status").GetString());

        var again = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = false, note = "vazgeçtim" });
        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal("Bu iş karar beklemiyor.", await Error(again));
        var after = await Json(await client.GetAsync($"/api/jobs/{id}"));
        Assert.Equal("approved", after.GetProperty("status").GetString());
        Assert.Equal("devam", after.GetProperty("decisionNote").GetString());
    }

    private async Task<(HttpClient Client, Guid Id)> GateJob()
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await client.PostAsJsonAsync("/api/projects", NewProject())).StatusCode);
        return (client, await WaitForScopeGate(client));
    }

    private async Task<int> EventCount(Guid id) =>
        (await _factory.Services.GetRequiredService<IJobStore>().ReadEventsAsync(id, 0, CancellationToken.None)).Count;

    [Fact]
    public async Task Local_decision_is_rejected_without_touching_the_job()
    {
        _factory.Settings["Bridge:AllowLocalDecisions"] = "false";
        var (client, id) = await GateJob();
        var before = await EventCount(id);

        var response = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "approve" });

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal(ApiMessages.LocalDecisionRejected, await Error(response));
        Assert.Equal("waitingGate", await GetStatus(client, id));
        Assert.Equal(before, await EventCount(id));
    }

    [Fact]
    public async Task Forwarding_header_does_not_make_a_local_decision_remote()
    {
        _factory.Settings["Bridge:AllowLocalDecisions"] = "false";
        _factory.RemoteIp = System.Net.IPAddress.Parse("100.64.0.5");
        _factory.LocalIp = System.Net.IPAddress.Parse("100.64.0.5");
        var (client, id) = await GateJob();
        using var request = new HttpRequestMessage(HttpMethod.Post, $"/api/jobs/{id}/decision")
        {
            Content = JsonContent.Create(new { action = "approve" }),
        };
        request.Headers.Add("X-Forwarded-For", "100.64.0.9");

        var response = await client.SendAsync(request);

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
        Assert.Equal("waitingGate", await GetStatus(client, id));
    }

    [Fact]
    public async Task Remote_decision_is_accepted_when_local_decisions_are_off()
    {
        _factory.Settings["Bridge:AllowLocalDecisions"] = "false";
        _factory.RemoteIp = System.Net.IPAddress.Parse("100.64.0.9");
        _factory.LocalIp = System.Net.IPAddress.Parse("100.64.0.5");
        var (client, id) = await GateJob();

        var response = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "approve" });

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("approved", (await Json(response)).GetProperty("status").GetString());
    }

    [Fact]
    public async Task Local_decision_is_accepted_when_allowed_and_address_unknown()
    {
        var (client, id) = await GateJob();

        var response = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "approve" });

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public async Task Rejection_requires_a_note()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var empty = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = false, note = " " });
        var withNote = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = false, note = "pazar küçük" });

        Assert.Equal(HttpStatusCode.BadRequest, empty.StatusCode);
        Assert.Equal("Ret gerekçesi boş olamaz.", await Error(empty));
        Assert.Equal("rejected", (await Json(withNote)).GetProperty("status").GetString());
    }

    [Fact]
    public async Task Last_event_id_resumes_without_gaps_or_duplicates()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);
        var all = await ReadEvents(client, id, r => r.Event == "gate");

        var resumed = await ReadEvents(client, id, r => r.Event == "gate", lastEventId: 2);

        Assert.Equal(3, resumed[0].Id);
        Assert.Equal(all.Skip(2).Select(r => r.Id), resumed.Select(r => r.Id));
    }

    [Fact]
    public async Task Unknown_job_is_404()
    {
        var client = _factory.CreateAuthorizedClient();
        var unknown = Guid.NewGuid();

        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/jobs/{unknown}")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/jobs/{unknown}/events")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.PostAsJsonAsync($"/api/jobs/{unknown}/decision", new { approve = true })).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.PostAsync($"/api/jobs/{unknown}/cancel", null)).StatusCode);
    }

    [Fact]
    public async Task Decision_on_running_job_is_409_and_cancel_stops_it()
    {
        var hold = new TaskCompletionSource();
        _factory.Runner.HoldAfterFirstLine = hold.Task;
        var client = _factory.CreateAuthorizedClient();
        var id = await CreateJob(client);
        await WaitForStatus(client, id, "running");

        var decision = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = true });
        var cancel = await client.PostAsync($"/api/jobs/{id}/cancel", null);
        var cancelAgain = await client.PostAsync($"/api/jobs/{id}/cancel", null);

        Assert.Equal(HttpStatusCode.Conflict, decision.StatusCode);
        Assert.Equal(HttpStatusCode.OK, cancel.StatusCode);
        Assert.Equal("cancelled", (await Json(cancel)).GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.Conflict, cancelAgain.StatusCode);
    }

    [Fact]
    public async Task List_is_newest_first_and_filters_by_project()
    {
        // Koşu bekletilir: zincir yeni iş açmasın, liste yalnız üç projenin ilk işlerini taşısın.
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();
        var first = await CreateJob(client);
        await Task.Delay(5);
        var other = await client.PostAsJsonAsync("/api/projects", NewProject("x", "baska"));
        await Task.Delay(5);
        // Üçüncü aktif proje sınırı aşar: gerekçeyle açılır.
        var third = await client.PostAsJsonAsync("/api/projects", new { id = "ucuncu", name = "Not Defteri", idea = "y", overrideReason = "liste testi" });
        var thirdId = (await Json(third)).GetProperty("jobs")[0].GetProperty("id").GetGuid();

        var all = await Json(await client.GetAsync("/api/jobs"));
        var filtered = await Json(await client.GetAsync("/api/jobs?projectId=not-defteri"));

        Assert.Equal(3, all.GetArrayLength());
        Assert.Equal(thirdId, all[0].GetProperty("id").GetGuid());
        Assert.Equal([first], filtered.EnumerateArray().Select(j => j.GetProperty("id").GetGuid()));
        Assert.Equal(HttpStatusCode.Created, other.StatusCode);
    }

    [Theory]
    [InlineData("Bridge:Token", "kisa")]
    [InlineData("Bridge:Token", "")]
    [InlineData("Bridge:ProjectsRoot", "")]
    public void Startup_fails_with_invalid_settings(string key, string value)
    {
        using var factory = new BridgeFactory();
        factory.Settings[key] = value;

        var ex = Assert.ThrowsAny<Exception>(() => factory.CreateClient());

        Assert.Contains("Köprü ayarları geçersiz", ex.ToString());
    }

    private static async Task<JsonElement> ProjectJobs(HttpClient client, string projectId = "not-defteri") =>
        await Json(await client.GetAsync($"/api/jobs?projectId={projectId}"));

    [Fact]
    public async Task Revise_without_note_is_400_and_job_keeps_waiting()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var empty = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "revise", note = "  " });
        var missing = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "revise" });

        Assert.Equal(HttpStatusCode.BadRequest, empty.StatusCode);
        Assert.Equal("Düzeltme notu boş olamaz.", await Error(empty));
        Assert.Equal(HttpStatusCode.BadRequest, missing.StatusCode);
        Assert.Equal("waitingGate", await GetStatus(client, id));
    }

    [Fact]
    public async Task Unknown_action_is_400()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var response = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "erteleme", note = "x" });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("Karar geçersiz.", await Error(response));
        Assert.Equal("waitingGate", await GetStatus(client, id));
    }

    [Fact]
    public async Task Revise_with_note_reruns_the_stage_with_the_note_and_second_decision_is_409()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var revise = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "revise", note = "yalnız Android" });

        Assert.Equal(HttpStatusCode.OK, revise.StatusCode);
        var body = await Json(revise);
        Assert.Equal("revised", body.GetProperty("status").GetString());
        Assert.Equal("yalnız Android", body.GetProperty("decisionNote").GetString());
        var events = await ReadEvents(client, id, r => r.Data.GetProperty("text").GetString()!.StartsWith("Düzeltme istendi:"));
        var revisedEvent = events[^1].Data;
        Assert.Equal("Düzeltme istendi: yalnız Android", revisedEvent.GetProperty("text").GetString());
        Assert.Equal("kullanici", revisedEvent.GetProperty("agent").GetString());
        Assert.Equal("status", revisedEvent.GetProperty("type").GetString());

        var latest = (await ProjectJobs(client))[0];
        Assert.NotEqual(id, latest.GetProperty("id").GetGuid());
        Assert.Equal("scope", latest.GetProperty("stage").GetString());
        Assert.Equal("revise", latest.GetProperty("reason").GetString());
        Assert.Equal("yalnız Android", latest.GetProperty("note").GetString());
        await WaitForStatus(client, latest.GetProperty("id").GetGuid(), "waitingGate");
        var scopeRuns = _factory.Runner.Specs.Where(s => _factory.Runner.RoleRan(s) == "sef.md").ToList();
        Assert.Equal(2, scopeRuns.Count);
        Assert.EndsWith("\n\nİlyas kapsam için düzeltme istedi: yalnız Android", scopeRuns[^1].Prompt);

        var again = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "revise", note = "bir daha" });
        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal("Bu iş karar beklemiyor.", await Error(again));
        Assert.Equal(3, (await ProjectJobs(client)).GetArrayLength());
    }

    [Fact]
    public async Task Revise_on_old_review_gate_without_item_is_409_and_job_keeps_waiting()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var scope = await WaitForScopeGate(client);
        // K4'ten kalan proje: maddesiz inceleme işi birleştirme kapısında (kuyruğa konmaz, elle taşınır).
        var store = _factory.Services.GetRequiredService<IJobStore>();
        Assert.NotNull(await store.TryMoveAsync(scope, JobStatus.WaitingGate, JobStatus.Approved, new JobPatch(), "kullanici",
            EventType.Status, "Onaylandı.", CancellationToken.None));
        var review = (await store.CreateNextAsync(scope, new NextJob(Stage.Review, "fikir"), CancellationToken.None))!;
        Assert.NotNull(await store.TryMoveAsync(review.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru",
            EventType.Status, "x", CancellationToken.None));
        Assert.NotNull(await store.TryMoveAsync(review.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(), "kopru",
            EventType.Gate, "birlestirme", CancellationToken.None));

        var response = await client.PostAsJsonAsync($"/api/jobs/{review.Id}/decision", new { action = "revise", note = "butonu büyüt" });

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Bu kapıda düzeltme istenemez.", await Error(response));
        Assert.Equal("waitingGate", await GetStatus(client, review.Id));
        Assert.Equal(3, (await ProjectJobs(client)).GetArrayLength());
    }

    [Fact]
    public async Task Old_approve_body_still_works_and_opens_plan()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var approve = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { approve = true });

        Assert.Equal(HttpStatusCode.OK, approve.StatusCode);
        Assert.Equal("approved", (await Json(approve)).GetProperty("status").GetString());
        Assert.Equal("plan", (await ProjectJobs(client))[0].GetProperty("stage").GetString());
    }

    [Fact]
    public async Task Approve_action_wins_over_the_old_bool()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);

        var response = await client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action = "approve", approve = false });

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("approved", (await Json(response)).GetProperty("status").GetString());
    }

    [Theory]
    [InlineData("approve")]
    [InlineData("revise")]
    public async Task Decision_racing_with_advance_creates_one_job(string action)
    {
        // Kapsamdan sonraki koşu bekletilir: yeni iş kuyrukta/koşuda kalır, zincir daha ileri gitmez.
        var client = _factory.CreateAuthorizedClient();
        await CreateJob(client);
        var id = await WaitForScopeGate(client);
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var pipeline = _factory.Services.GetRequiredService<PipelineService>();

        var decision = client.PostAsJsonAsync($"/api/jobs/{id}/decision", new { action, note = "not" });
        var advances = Enumerable.Range(0, 8).Select(_ => Task.Run(() => pipeline.AdvanceAsync("not-defteri", CancellationToken.None))).ToList();
        var response = await decision;
        await Task.WhenAll(advances);
        await pipeline.AdvanceAsync("not-defteri", CancellationToken.None);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var jobs = await ProjectJobs(client);
        Assert.Equal(3, jobs.GetArrayLength());
        Assert.Equal(action == "approve" ? "plan" : "scope", jobs[0].GetProperty("stage").GetString());
    }
}
