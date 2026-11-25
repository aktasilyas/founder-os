using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Api;

public sealed class ProjectEndpointsTests : IDisposable
{
    private const string Idea = "Serbest çalışanlar için fatura takibi";
    private readonly BridgeFactory _factory = new();

    public ProjectEndpointsTests()
    {
        // Geliştirici koşusu proje klasörüne bir dosya yazar (gerçek git ile dal, fark ve birleştirme).
        _factory.Runner.Script = WriteFileInDevelop;
        // Doğrulama: komutlar geçer; `flutter pub get` izlenen bir dosyayı değiştirir (köprü dalda commit etmeli).
        _factory.Commands.Handler = (dir, command) =>
        {
            if (command == "flutter pub get")
            {
                File.WriteAllText(Path.Combine(dir, "pubspec.lock"), "# kilit\n");
            }
            return new CommandResult(0, command + " tamam");
        };
    }

    public void Dispose() => _factory.Dispose();

    private string ProjectsRoot => _factory.Settings["Bridge:ProjectsRoot"]!;

    /// <summary>Tek maddelik kuruluş belgesi: madde birleşince proje biter.</summary>
    private const string OneItemPlan = """
        # Mimari

        ## Teknoloji
        - Flutter.

        ## Kararlar
        - Tek ekran: ilk dilim için yeterli.

        # Yol haritası

        ## Özellikler
        1. İlk ekran: Uygulama açılınca ilk ekran görünür.
        """;

    /// <summary>Görev yeni bir paket bildirir: eşik onu İlyas'a sorar, iş birleştirme kapısında bekler (kendiliğinden birleşmez).</summary>
    private const string OneTask = """
        # Görev: İlk ekran

        ## Amaç
        Uygulama açılınca ilk ekran görünür.

        ## Dokunulacak yerler
        - `lib/`
        - `pubspec.yaml`

        ## Yeni bağımlılık
        - `uuid`: kimlik için.
        """;

    private const string MergeableReview = "## Hüküm\nHüküm: birleştirilebilir\n\n## Bulgular\nBulgu yok\n";

    /// <summary>
    /// Mimar koşuları tek maddelik plan ve görev döner; geliştirici proje klasörüne dosya ve bildirilmiş paketli `pubspec.yaml` yazar;
    /// inceleyici birleştirilebilir der.
    /// </summary>
    private static RunScript? WriteFileInDevelop(AgentRunSpec spec) => FakeAgentRunner.RoleOf(spec) switch
    {
        "mimar-plan.md" => new RunScript(FakeAgentRunner.ResultLines(OneItemPlan)),
        "mimar-gorev.md" => new RunScript(FakeAgentRunner.ResultLines(OneTask)),
        "gelistirici.md" => new RunScript(Act: dir =>
        {
            Directory.CreateDirectory(Path.Combine(dir, "lib"));
            File.WriteAllText(Path.Combine(dir, "lib", "ozellik.dart"), "void main() {}\n");
            File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), "name: deneme\ndependencies:\n  uuid: ^4.0.0\n");
        }),
        "inceleyici.md" => new RunScript(FakeAgentRunner.ResultLines(MergeableReview)),
        _ => null,
    };

    /// <summary>Kapsam kapısındaki projeyi onaylar, plan kapısını da onaylar; birleştirme kapısına dek bekler.</summary>
    private static async Task<JsonElement> ApproveUntilReview(HttpClient client, string id = "fatura-takip")
    {
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client, id)), true)).StatusCode);
        var atPlan = await WaitForGate(client, "plan", id);
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atPlan), true)).StatusCode);
        return await WaitForGate(client, "birlestirme", id);
    }

    private static async Task<JsonElement> Json(HttpResponseMessage response) =>
        JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement.Clone();

    private static async Task<string> Error(HttpResponseMessage response) => (await Json(response)).GetProperty("error").GetString()!;

    private static Task<HttpResponseMessage> PostProject(HttpClient client, string id, string name = "Fatura Takip", string idea = Idea) =>
        client.PostAsJsonAsync("/api/projects", new { id, name, idea });

    private static async Task<JsonElement> CreateProject(HttpClient client, string id = "fatura-takip")
    {
        var response = await PostProject(client, id);
        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return await Json(response);
    }

    private static async Task<JsonElement> GetProject(HttpClient client, string id = "fatura-takip") =>
        await Json(await client.GetAsync($"/api/projects/{id}"));

    private static async Task<JsonElement> WaitForPhase(HttpClient client, string phase, string id = "fatura-takip")
    {
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (true)
        {
            var project = await GetProject(client, id);
            if (project.GetProperty("phase").GetString() == phase)
            {
                return project;
            }
            Assert.True(DateTime.UtcNow < deadline, $"Proje {phase} olmadı: {project}");
            await Task.Delay(20);
        }
    }

    private static Guid LatestJobId(JsonElement project) => project.GetProperty("jobs").EnumerateArray().Last().GetProperty("id").GetGuid();

    private static Task<HttpResponseMessage> Decide(HttpClient client, Guid jobId, bool approve, string? note = null) =>
        client.PostAsJsonAsync($"/api/jobs/{jobId}/decision", new { approve, note });

    private static bool IsGate(SseRecord r, string gate) => r.Event == "gate" && r.Data.GetProperty("text").GetString() == gate;

    private sealed record SseRecord(long Id, string Event, JsonElement Data)
    {
        public string Stage => Data.GetProperty("stage").GetString()!;
        public string Agent => Data.GetProperty("agent").GetString()!;
        public long GlobalId => Data.GetProperty("globalId").GetInt64();
    }

    /// <summary>Proje akışını okur; <paramref name="until"/> doğru dönen kayda dek kayıtları toplar.</summary>
    private static async Task<List<SseRecord>> ReadProjectEvents(HttpClient client, string projectId, Func<SseRecord, bool> until,
        long? lastEventId = null)
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(20));
        using var request = new HttpRequestMessage(HttpMethod.Get, $"/api/projects/{projectId}/events");
        if (lastEventId is not null)
        {
            request.Headers.Add("Last-Event-ID", lastEventId.ToString());
        }
        using var response = await client.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, cts.Token);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Equal("text/event-stream", response.Content.Headers.ContentType?.MediaType);
        using var reader = new StreamReader(await response.Content.ReadAsStreamAsync(cts.Token));
        var records = new List<SseRecord>();
        long recordId = 0;
        var recordEvent = "";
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
                var record = new SseRecord(recordId, recordEvent, JsonDocument.Parse(line[6..]).RootElement.Clone());
                records.Add(record);
                if (until(record))
                {
                    break;
                }
            }
        }
        return records;
    }

    /// <summary>Ardışık yinelenenler atılmış aşama dizisi.</summary>
    private static List<string> StageSequence(IEnumerable<SseRecord> records)
    {
        var stages = new List<string>();
        foreach (var r in records)
        {
            if (stages.Count == 0 || stages[^1] != r.Stage)
            {
                stages.Add(r.Stage);
            }
        }
        return stages;
    }

    private static void AssertStrictlyIncreasing(List<SseRecord> records)
    {
        for (var i = 1; i < records.Count; i++)
        {
            Assert.True(records[i].GlobalId > records[i - 1].GlobalId, $"globalId artmıyor: {records[i - 1].GlobalId} → {records[i].GlobalId}");
        }
        Assert.All(records, r => Assert.Equal(r.Id, r.GlobalId));
    }

    [Fact]
    public async Task Create_returns_201_with_project_and_opens_folder_from_template()
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();

        var response = await PostProject(client, "fatura-takip");
        var body = await Json(response);

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal("/api/projects/fatura-takip", response.Headers.Location?.OriginalString);
        Assert.Equal("fatura-takip", body.GetProperty("id").GetString());
        Assert.Equal("Fatura Takip", body.GetProperty("name").GetString());
        Assert.Equal(Idea, body.GetProperty("idea").GetString());
        Assert.Equal("working", body.GetProperty("phase").GetString());
        Assert.Equal("research", body.GetProperty("stage").GetString());
        Assert.Equal(JsonValueKind.Null, body.GetProperty("gate").ValueKind);
        Assert.Equal(JsonValueKind.Null, body.GetProperty("branch").ValueKind);
        var job = Assert.Single(body.GetProperty("jobs").EnumerateArray());
        Assert.Equal("research", job.GetProperty("stage").GetString());
        Assert.Equal(Idea, job.GetProperty("input").GetString());

        var dir = Path.Combine(ProjectsRoot, "fatura-takip");
        Assert.True(Directory.Exists(Path.Combine(dir, ".git")));
        Assert.Contains("Fatura Takip", File.ReadAllText(Path.Combine(dir, "AGENTS.md")));
        Assert.Equal("chore: project skeleton", GitRaw.Run(dir, "log", "-1", "--format=%s").Trim());
    }

    [Fact]
    public async Task Same_id_is_409_and_creates_nothing()
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);

        var again = await PostProject(client, "fatura-takip", "Başka", "başka fikir");

        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        var body = await Json(again);
        Assert.Equal("Bu kimlikle bir proje zaten var.", body.GetProperty("error").GetString());
        Assert.Equal("projectIdTaken", body.GetProperty("rule").GetString());
        var project = await GetProject(client);
        Assert.Equal("Fatura Takip", project.GetProperty("name").GetString());
        Assert.Single(project.GetProperty("jobs").EnumerateArray());
    }

    [Fact]
    public async Task Existing_non_empty_folder_is_409_and_neither_folder_nor_database_is_touched()
    {
        var client = _factory.CreateAuthorizedClient();
        var dir = Path.Combine(ProjectsRoot, "eski-klasor");
        Directory.CreateDirectory(dir);
        File.WriteAllText(Path.Combine(dir, "not.txt"), "elle yazıldı");

        var response = await PostProject(client, "eski-klasor");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Proje klasörü zaten var.", await Error(response));
        Assert.Equal(["not.txt"], Directory.EnumerateFileSystemEntries(dir).Select(Path.GetFileName));
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/projects/eski-klasor")).StatusCode);
        Assert.Equal(0, (await Json(await client.GetAsync("/api/projects"))).GetArrayLength());
    }

    [Theory]
    [InlineData("../x", "Ad", "fikir", "Proje kimliği geçersiz.")]
    [InlineData("Buyuk", "Ad", "fikir", "Proje kimliği geçersiz.")]
    [InlineData("gecerli", "  ", "fikir", "Proje adı boş olamaz.")]
    [InlineData("gecerli", "Ad", "   ", "Fikir metni boş olamaz.")]
    public async Task Invalid_project_is_400_with_turkish_message(string id, string name, string idea, string message)
    {
        var client = _factory.CreateAuthorizedClient();

        var response = await PostProject(client, id, name, idea);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal(message, await Error(response));
        Assert.False(Directory.Exists(Path.Combine(ProjectsRoot, "gecerli")));
    }

    [Fact]
    public async Task Name_and_idea_lengths_are_limited()
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();

        var longName = await PostProject(client, "a", new string('ş', 81));
        var longIdea = await PostProject(client, "b", "Ad", new string('ş', 8001));
        var justRight = await PostProject(client, "c", new string('ş', 80), new string('ş', 8000));

        Assert.Equal(HttpStatusCode.BadRequest, longName.StatusCode);
        Assert.Equal("Proje adı en çok 80 karakter olabilir.", await Error(longName));
        Assert.Equal(HttpStatusCode.BadRequest, longIdea.StatusCode);
        Assert.Equal("Fikir metni en çok 8000 karakter olabilir.", await Error(longIdea));
        Assert.Equal(HttpStatusCode.Created, justRight.StatusCode);
    }

    [Fact]
    public async Task Full_chain_runs_through_both_gates_and_merges()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);

        // 1. Araştırma ve kapsam: kapsam kapısına dek tek akış.
        var first = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "kapsam"));
        Assert.Equal(["research", "scope"], StageSequence(first));
        AssertStrictlyIncreasing(first);
        Assert.Equal("Sıraya alındı", first[0].Data.GetProperty("text").GetString());
        Assert.Contains(first, r => r.Stage == "research" && r.Agent == "arastirmaci");
        Assert.Contains(first, r => r.Stage == "scope" && r.Agent == "sef");

        var atScope = await GetProject(client);
        Assert.Equal("awaitingDecision", atScope.GetProperty("phase").GetString());
        Assert.Equal("kapsam", atScope.GetProperty("gate").GetString());
        Assert.Equal("scope", atScope.GetProperty("stage").GetString());
        Assert.Equal(JsonValueKind.Null, atScope.GetProperty("branch").ValueKind);
        Assert.Equal(["research", "scope"], atScope.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));
        var scopeJob = LatestJobId(atScope);
        Assert.Equal(first[^1].Data.GetProperty("jobId").GetGuid(), scopeJob);

        // 2. Onay kuruluşu açar: mimar plan kapısına dek (sözleşme değişti: K4'te doğrudan geliştirmeye giderdi).
        var approveScope = await Decide(client, scopeJob, true, "devam");
        Assert.Equal(HttpStatusCode.OK, approveScope.StatusCode);
        var planEvents = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "plan"), lastEventId: first[^1].Id);
        Assert.Equal(["scope", "plan"], StageSequence(planEvents));
        Assert.Contains(planEvents, r => r.Stage == "plan" && r.Agent == "mimar");
        var atPlan = await GetProject(client);
        Assert.Equal("plan", atPlan.GetProperty("gate").GetString());

        // 3. Plan onayı: görev tanımı, geliştirme ve inceleme, birleştirme kapısına dek.
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atPlan), true)).StatusCode);
        var second = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "birlestirme"), lastEventId: planEvents[^1].Id);
        Assert.True(second[0].GlobalId > first[^1].GlobalId);
        AssertStrictlyIncreasing(second);
        Assert.Equal(["plan", "spec", "develop", "verify", "review"], StageSequence(second));
        Assert.Contains(second, r => r.Stage == "develop" && r.Agent == "gelistirici");
        var verifyTools = second.Where(r => r.Stage == "verify" && r.Data.GetProperty("type").GetString() == "tool").ToList();
        Assert.All(verifyTools, r => Assert.Equal("kopru", r.Agent));
        Assert.Equal(["flutter pub get: geçti", "flutter analyze: geçti", "flutter test: geçti"],
            verifyTools.Select(r => r.Data.GetProperty("text").GetString()));
        Assert.Contains(second, r => r.Stage == "review" && r.Agent == "inceleyici");

        var atReview = await GetProject(client);
        Assert.Equal("awaitingDecision", atReview.GetProperty("phase").GetString());
        Assert.Equal("birlestirme", atReview.GetProperty("gate").GetString());
        Assert.Equal("review", atReview.GetProperty("stage").GetString());
        var branch = atReview.GetProperty("branch").GetString()!;
        var developJob = atReview.GetProperty("jobs").EnumerateArray().Single(j => j.GetProperty("stage").GetString() == "develop");
        Assert.Equal("ozellik/01-" + developJob.GetProperty("id").GetGuid().ToString("N")[..8], branch);
        Assert.Equal(1, developJob.GetProperty("featureSeq").GetInt32());

        // 4. Birleştirme onayı birleştirir; bekleyen madde kalmadığı için proje biter.
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atReview), true)).StatusCode);
        var merged = await WaitForPhase(client, "merged");
        Assert.Equal("merge", merged.GetProperty("stage").GetString());
        Assert.Equal(JsonValueKind.Null, merged.GetProperty("gate").ValueKind);
        Assert.Equal(branch, merged.GetProperty("branch").GetString());
        Assert.Equal(["research", "scope", "plan", "spec", "develop", "verify", "review", "merge"],
            merged.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));

        var dir = Path.Combine(ProjectsRoot, "fatura-takip");
        Assert.Equal("void main() {}\n", GitRaw.Run(dir, "show", "main:lib/ozellik.dart"));
        Assert.Equal("merge: İlk ekran", GitRaw.Run(dir, "log", "-1", "--format=%s", "main").Trim());
        Assert.Equal("# kilit\n", GitRaw.Run(dir, "show", "main:pubspec.lock"));
        Assert.Contains("flutter test", GitRaw.Run(dir, "show", "main:cikti/ozellikler/01-ilk-ekran/dogrulama.md"));
        var last = await ReadProjectEvents(client, "fatura-takip", r => r.Data.GetProperty("text").GetString() == "İlk ekran ana dala birleştirildi.",
            lastEventId: second[^1].Id);
        Assert.Equal("merge", last[^1].Stage);
    }

    [Fact]
    public async Task Delete_archives_project_hides_it_from_list_and_keeps_it_readable()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "deneme");
        await CreateProject(client, "fatura-takip");
        await WaitForPhase(client, "awaitingDecision", "deneme");
        await WaitForPhase(client, "awaitingDecision", "fatura-takip");
        var eventsBefore = await ReadProjectEvents(client, "deneme", r => IsGate(r, "kapsam"));

        var delete = await client.DeleteAsync("/api/projects/deneme");

        Assert.Equal(HttpStatusCode.NoContent, delete.StatusCode);
        var list = await Json(await client.GetAsync("/api/projects"));
        Assert.Equal(["fatura-takip"], list.EnumerateArray().Select(p => p.GetProperty("id").GetString()));
        Assert.Equal(JsonValueKind.Null, list[0].GetProperty("archivedAt").ValueKind);
        var archivedList = await Json(await client.GetAsync("/api/projects?archived=true"));
        Assert.Equal(["deneme"], archivedList.EnumerateArray().Select(p => p.GetProperty("id").GetString()));

        var archived = await GetProject(client, "deneme");
        Assert.Equal(JsonValueKind.String, archived.GetProperty("archivedAt").ValueKind);
        Assert.Equal(2, archived.GetProperty("jobs").GetArrayLength());
        var eventsAfter = await ReadProjectEvents(client, "deneme", r => IsGate(r, "kapsam"));
        Assert.Equal(eventsBefore.Select(r => r.GlobalId), eventsAfter.Select(r => r.GlobalId));
        Assert.True(Directory.Exists(Path.Combine(ProjectsRoot, "deneme", ".git")), "Proje klasörü yerinde kalmalı.");

        // Zaten arşivli: yine 204. Aynı kimlikle yeni proje açılamaz.
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync("/api/projects/deneme")).StatusCode);
        var again = await PostProject(client, "deneme");
        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal("Bu kimlikle bir proje zaten var.", await Error(again));
    }

    private static async Task<JsonElement> WaitForGate(HttpClient client, string gate, string id)
    {
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (true)
        {
            var project = await GetProject(client, id);
            if (project.GetProperty("gate").GetString() == gate)
            {
                return project;
            }
            Assert.True(DateTime.UtcNow < deadline, $"Proje {gate} kapısına gelmedi: {project}");
            await Task.Delay(20);
        }
    }

    private static Task<HttpResponseMessage> PostWithOverride(HttpClient client, string id, string? reason) =>
        client.PostAsJsonAsync("/api/projects", new { id, name = id, idea = Idea, overrideReason = reason });

    private string ProjectDirs() => string.Join(",", Directory.Exists(ProjectsRoot)
        ? Directory.GetDirectories(ProjectsRoot).Select(d => Path.GetFileName(d)).Order()
        : []);

    [Fact]
    public async Task Third_active_project_is_409_with_rule_and_active_list_and_creates_no_folder()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "bir");
        await CreateProject(client, "iki");
        await WaitForPhase(client, "awaitingDecision", "bir");
        await WaitForPhase(client, "awaitingDecision", "iki");

        var response = await PostProject(client, "uc");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        var body = await Json(response);
        Assert.Equal("En çok 2 aktif proje olabilir.", body.GetProperty("error").GetString());
        Assert.Equal("activeProjects", body.GetProperty("rule").GetString());
        var active = body.GetProperty("active").EnumerateArray().ToList();
        Assert.Equal(["bir", "iki"], active.Select(a => a.GetProperty("id").GetString()).Order());
        Assert.Equal("Fatura Takip", active[0].GetProperty("name").GetString());
        Assert.Equal("bir,iki", ProjectDirs());
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/projects/uc")).StatusCode);
    }

    [Fact]
    public async Task Override_reason_opens_project_and_writes_user_status_event_on_first_job()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "bir");
        await CreateProject(client, "iki");
        await WaitForPhase(client, "awaitingDecision", "bir");
        await WaitForPhase(client, "awaitingDecision", "iki");

        var response = await PostWithOverride(client, "uc", "  acil müşteri işi  ");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var firstJob = (await Json(response)).GetProperty("jobs")[0].GetProperty("id").GetGuid();
        var events = await ReadProjectEvents(client, "uc", r => IsGate(r, "kapsam"));
        var overrideEvent = Assert.Single(events, r => r.Agent == "kullanici");
        Assert.Equal("status", overrideEvent.Data.GetProperty("type").GetString());
        Assert.Equal("Sınır aşıldı: acil müşteri işi", overrideEvent.Data.GetProperty("text").GetString());
        Assert.Equal(firstJob, overrideEvent.Data.GetProperty("jobId").GetGuid());
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   \t ")]
    public async Task Blank_override_reason_is_still_409(string? reason)
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "bir");
        await CreateProject(client, "iki");

        var response = await PostWithOverride(client, "uc", reason);

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("activeProjects", (await Json(response)).GetProperty("rule").GetString());
    }

    [Fact]
    public async Task Override_reason_over_500_chars_is_400()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "bir");
        await CreateProject(client, "iki");

        var response = await PostWithOverride(client, "uc", new string('a', 501));

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task Merged_stopped_and_archived_projects_do_not_count_as_active()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "birlesen");
        await CreateProject(client, "duran");
        await WaitForGate(client, "kapsam", "birlesen");
        await WaitForGate(client, "kapsam", "duran");
        await ApproveUntilReview(client, "birlesen");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client, "birlesen")), true)).StatusCode);
        await WaitForPhase(client, "merged", "birlesen");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client, "duran")), false, "vazgeçtim")).StatusCode);
        await WaitForPhase(client, "stopped", "duran");
        await CreateProject(client, "arsivli");
        await WaitForPhase(client, "awaitingDecision", "arsivli");
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync("/api/projects/arsivli")).StatusCode);

        Assert.Equal(HttpStatusCode.Created, (await PostProject(client, "yeni-bir")).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await PostProject(client, "yeni-iki")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await PostProject(client, "yeni-uc")).StatusCode);
    }

    [Fact]
    public async Task Failed_project_counts_as_active()
    {
        _factory.Runner.Script = spec =>
            FakeAgentRunner.RoleOf(spec) == "arastirmaci.md" ? new RunScript(Samples.Lines("giris-yok"), ExitCode: 1) : null;
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "bir");
        await CreateProject(client, "iki");
        await WaitForPhase(client, "failed", "bir");
        await WaitForPhase(client, "failed", "iki");

        Assert.Equal(HttpStatusCode.Conflict, (await PostProject(client, "uc")).StatusCode);
    }

    [Fact]
    public async Task Summary_and_detail_carry_last_event_time_equal_to_the_latest_event()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await WaitForGate(client, "kapsam", "fatura-takip");
        var events = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "kapsam"));
        var expected = events[^1].Data.GetProperty("ts").GetDateTimeOffset();

        var detail = await GetProject(client);
        var summary = (await Json(await client.GetAsync("/api/projects")))[0];

        Assert.Equal(expected, detail.GetProperty("lastEventAt").GetDateTimeOffset());
        Assert.Equal(expected, summary.GetProperty("lastEventAt").GetDateTimeOffset());
    }

    [Fact]
    public async Task Verify_job_result_is_the_verification_report()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await WaitForGate(client, "kapsam", "fatura-takip");
        var atReview = await ApproveUntilReview(client);

        var verify = atReview.GetProperty("jobs").EnumerateArray().Single(j => j.GetProperty("stage").GetString() == "verify");

        Assert.Contains("Sonuç: geçti.", verify.GetProperty("result").GetString());
    }

    [Fact]
    public async Task Delete_unknown_project_is_404()
    {
        var client = _factory.CreateAuthorizedClient();

        var delete = await client.DeleteAsync("/api/projects/yok");

        Assert.Equal(HttpStatusCode.NotFound, delete.StatusCode);
        Assert.Equal("Proje bulunamadı.", await Error(delete));
    }

    [Fact]
    public async Task Delete_project_with_running_job_is_409_and_writes_nothing()
    {
        var hold = new TaskCompletionSource();
        _factory.Runner.HoldAfterFirstLine = hold.Task;
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var deadline = DateTime.UtcNow.AddSeconds(10);
        while (_factory.Runner.Running == 0)
        {
            Assert.True(DateTime.UtcNow < deadline, "Koşu başlamadı.");
            await Task.Delay(20);
        }

        var delete = await client.DeleteAsync("/api/projects/fatura-takip");

        Assert.Equal(HttpStatusCode.Conflict, delete.StatusCode);
        Assert.Equal("Projenin süren işi var; önce iptal et.", await Error(delete));
        Assert.Equal(JsonValueKind.Null, (await GetProject(client)).GetProperty("archivedAt").ValueKind);
        Assert.Single((await Json(await client.GetAsync("/api/projects"))).EnumerateArray());
        hold.SetResult();
        await WaitForPhase(client, "awaitingDecision");
    }

    [Fact]
    public async Task Rejected_scope_stops_project_and_creates_no_job()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var atScope = await WaitForPhase(client, "awaitingDecision");

        var reject = await Decide(client, LatestJobId(atScope), false, "pazar küçük");
        await Task.Delay(200);
        var stopped = await GetProject(client);

        Assert.Equal(HttpStatusCode.OK, reject.StatusCode);
        Assert.Equal("stopped", stopped.GetProperty("phase").GetString());
        Assert.Equal(JsonValueKind.Null, stopped.GetProperty("gate").ValueKind);
        Assert.Equal(2, stopped.GetProperty("jobs").GetArrayLength());
        Assert.Equal("pazar küçük", stopped.GetProperty("jobs")[1].GetProperty("decisionNote").GetString());
    }

    [Fact]
    public async Task Last_event_id_resumes_project_stream_without_gaps_or_duplicates()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var all = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "kapsam"));

        var resumed = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "kapsam"), lastEventId: all[2].Id);

        Assert.Equal(all.Skip(3).Select(r => r.Id), resumed.Select(r => r.Id));
        Assert.Equal(all.Skip(3).Select(r => r.Data.GetProperty("text").GetString()), resumed.Select(r => r.Data.GetProperty("text").GetString()));
    }

    [Fact]
    public async Task Failed_job_is_retried_in_the_same_stage_only_while_it_is_the_latest()
    {
        var researchRuns = 0;
        _factory.Runner.Script = spec =>
            FakeAgentRunner.RoleOf(spec) == "arastirmaci.md" && Interlocked.Increment(ref researchRuns) == 1
                ? new RunScript(Samples.Lines("giris-yok"), ExitCode: 1)
                : WriteFileInDevelop(spec);
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);

        var failed = await WaitForPhase(client, "failed");
        var failedJob = failed.GetProperty("jobs")[0];
        Assert.StartsWith(FailureMessages.LoginExpired, failedJob.GetProperty("error").GetString());
        var failedId = failedJob.GetProperty("id").GetGuid();

        var retry = await client.PostAsync($"/api/jobs/{failedId}/retry", null);
        Assert.Equal(HttpStatusCode.Created, retry.StatusCode);
        var retried = await Json(retry);
        var retriedId = retried.GetProperty("id").GetGuid();
        Assert.Equal($"/api/jobs/{retriedId}", retry.Headers.Location?.OriginalString);
        Assert.Equal("research", retried.GetProperty("stage").GetString());
        Assert.Equal("fatura-takip", retried.GetProperty("projectId").GetString());

        // Yeniden denenen araştırma başarılı; zincir kapsam kapısına gelir.
        var atScope = await WaitForPhase(client, "awaitingDecision");
        Assert.Equal(["research", "research", "scope"], atScope.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));
        Assert.Equal("done", atScope.GetProperty("jobs")[1].GetProperty("status").GetString());

        // Son iş olmayan başarısız iş, başarılı iş ve kapıda bekleyen iş yeniden denenemez.
        foreach (var id in new[] { failedId, retriedId, LatestJobId(atScope) })
        {
            var again = await client.PostAsync($"/api/jobs/{id}/retry", null);
            Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
            Assert.Equal("Bu iş yeniden denenemez.", await Error(again));
        }
        Assert.Equal(3, (await GetProject(client)).GetProperty("jobs").GetArrayLength());
    }

    [Fact]
    public async Task Retry_of_a_failed_spec_keeps_its_item()
    {
        var specRuns = 0;
        _factory.Runner.Script = spec =>
            FakeAgentRunner.RoleOf(spec) == "mimar-gorev.md" && Interlocked.Increment(ref specRuns) == 1
                ? new RunScript(FakeAgentRunner.ResultLines("Görevi yazamadım."))
                : WriteFileInDevelop(spec);
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await WaitForGate(client, "kapsam", "fatura-takip");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client)), true)).StatusCode);
        var atPlan = await WaitForGate(client, "plan", "fatura-takip");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atPlan), true)).StatusCode);
        var failed = await WaitForPhase(client, "failed");
        var failedJob = failed.GetProperty("jobs").EnumerateArray().Last();
        Assert.Equal("spec", failedJob.GetProperty("stage").GetString());

        var retry = await client.PostAsync($"/api/jobs/{failedJob.GetProperty("id").GetGuid()}/retry", null);

        Assert.Equal(HttpStatusCode.Created, retry.StatusCode);
        var retried = await Json(retry);
        Assert.Equal("spec", retried.GetProperty("stage").GetString());
        Assert.Equal(1, retried.GetProperty("featureSeq").GetInt32());
        await WaitForGate(client, "birlestirme", "fatura-takip");
    }

    [Fact]
    public async Task Cancelled_job_can_be_retried()
    {
        var hold = new TaskCompletionSource();
        _factory.Runner.HoldAfterFirstLine = hold.Task;
        var client = _factory.CreateAuthorizedClient();
        var created = await CreateProject(client);
        var first = LatestJobId(created);
        await WaitForPhase(client, "working");
        var deadline = DateTime.UtcNow.AddSeconds(10);
        while ((await Json(await client.GetAsync($"/api/jobs/{first}"))).GetProperty("status").GetString() != "running")
        {
            Assert.True(DateTime.UtcNow < deadline, "İş koşmaya başlamadı.");
            await Task.Delay(20);
        }

        var cancel = await client.PostAsync($"/api/jobs/{first}/cancel", null);
        Assert.Equal("cancelled", (await Json(cancel)).GetProperty("status").GetString());
        Assert.Equal("failed", (await GetProject(client)).GetProperty("phase").GetString());
        hold.SetResult();
        _factory.Runner.HoldAfterFirstLine = null;

        var retry = await client.PostAsync($"/api/jobs/{first}/retry", null);

        Assert.Equal(HttpStatusCode.Created, retry.StatusCode);
        Assert.Equal("research", (await Json(retry)).GetProperty("stage").GetString());
        await WaitForPhase(client, "awaitingDecision");
    }

    [Fact]
    public async Task Retry_on_a_dirty_tree_is_refused_and_creates_no_job()
    {
        _factory.Runner.Lines = Samples.Lines("giris-yok");
        _factory.Runner.ExitCode = 1;
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var failed = await WaitForPhase(client, "failed");
        // Ör. bir git hatası çıktı dosyasını commit'lenmemiş bıraktı.
        File.WriteAllText(Path.Combine(ProjectsRoot, "fatura-takip", "cikti", "arastirma.md"), "yarım");
        _factory.Runner.Lines = Samples.Lines("basit");
        _factory.Runner.ExitCode = 0;

        var retry = await client.PostAsync($"/api/jobs/{LatestJobId(failed)}/retry", null);

        Assert.Equal(HttpStatusCode.Conflict, retry.StatusCode);
        Assert.Equal("Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et.", await Error(retry));
        Assert.Equal(1, (await GetProject(client)).GetProperty("jobs").GetArrayLength());
        Assert.Single(_factory.Runner.Specs);

        // Klasör temizlenince yeniden deneme açılır.
        File.Delete(Path.Combine(ProjectsRoot, "fatura-takip", "cikti", "arastirma.md"));
        var again = await client.PostAsync($"/api/jobs/{LatestJobId(failed)}/retry", null);
        Assert.Equal(HttpStatusCode.Created, again.StatusCode);
    }

    [Fact]
    public async Task List_is_newest_first_without_jobs()
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "birinci");
        await Task.Delay(5);
        await CreateProject(client, "ikinci");

        var list = await Json(await client.GetAsync("/api/projects"));

        Assert.Equal(["ikinci", "birinci"], list.EnumerateArray().Select(p => p.GetProperty("id").GetString()));
        Assert.All(list.EnumerateArray(), p =>
        {
            Assert.Equal("research", p.GetProperty("stage").GetString());
            Assert.Equal("working", p.GetProperty("phase").GetString());
            Assert.False(p.TryGetProperty("jobs", out _));
        });
    }

    [Fact]
    public async Task Unknown_project_and_job_are_404()
    {
        var client = _factory.CreateAuthorizedClient();

        var get = await client.GetAsync("/api/projects/yok");
        var events = await client.GetAsync("/api/projects/yok/events");
        var retry = await client.PostAsync($"/api/jobs/{Guid.NewGuid()}/retry", null);

        Assert.Equal(HttpStatusCode.NotFound, get.StatusCode);
        Assert.Equal("Proje bulunamadı.", await Error(get));
        Assert.Equal(HttpStatusCode.NotFound, events.StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, retry.StatusCode);
        Assert.Equal("İş bulunamadı.", await Error(retry));
    }

    [Fact]
    public async Task Creating_jobs_directly_is_removed()
    {
        var client = _factory.CreateAuthorizedClient();

        var response = await client.PostAsJsonAsync("/api/jobs", new { projectId = "not-defteri", stage = "research", input = "fikir" });

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
        Assert.False(Directory.Exists(Path.Combine(ProjectsRoot, "not-defteri")));
    }

    [Theory]
    [InlineData("POST", "/api/projects")]
    [InlineData("GET", "/api/projects")]
    [InlineData("GET", "/api/projects/fatura-takip")]
    [InlineData("GET", "/api/projects/fatura-takip/events")]
    [InlineData("POST", "/api/jobs/00000000-0000-0000-0000-000000000001/retry")]
    public async Task Project_endpoints_need_the_token(string method, string path)
    {
        var anonymous = _factory.CreateClient();
        using var request = new HttpRequestMessage(new HttpMethod(method), path);
        if (method == "POST")
        {
            request.Content = JsonContent.Create(new { id = "fatura-takip", name = "Ad", idea = "fikir" });
        }

        var response = await anonymous.SendAsync(request);

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
        Assert.Equal("", await response.Content.ReadAsStringAsync());
        Assert.False(Directory.Exists(Path.Combine(ProjectsRoot, "fatura-takip")));
    }

    [Fact]
    public async Task Summary_and_detail_carry_last_activity_of_latest_non_message_event()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);

        var detail = await WaitForPhase(client, "awaitingDecision");
        var summary = (await Json(await client.GetAsync("/api/projects"))).EnumerateArray().Single();

        foreach (var activity in new[] { detail.GetProperty("lastActivity"), summary.GetProperty("lastActivity") })
        {
            Assert.Equal("gate", activity.GetProperty("type").GetString());
            Assert.Equal("scope", activity.GetProperty("stage").GetString());
            Assert.Equal("kapsam", activity.GetProperty("text").GetString());
            Assert.False(string.IsNullOrEmpty(activity.GetProperty("agent").GetString()));
            Assert.True(activity.GetProperty("ts").TryGetDateTimeOffset(out _));
        }
    }
}
