using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Infrastructure;
using FounderOs.Bridge.Tests.Support;
using Microsoft.Extensions.DependencyInjection;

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
            return new CommandResult(0, command == "flutter test" ? FakeCommandRunner.PassingTestOutput : command + " tamam");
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

        ## Kabul ölçütleri
        1. Uygulama açılınca ilk ekran görünür.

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
        await WaitForGate(client, "kapsam", id);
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

    private static Task<HttpResponseMessage> PostWithSourceIdea(HttpClient client, string id, string? sourceIdeaId, string? overrideReason = null) =>
        client.PostAsJsonAsync("/api/projects", new { id, name = id, idea = Idea, sourceIdeaId, overrideReason });

    [Theory]
    [InlineData("0")]
    [InlineData("Radar_2026-a")]
    [InlineData("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-")]
    public async Task Source_idea_id_is_returned_on_create_list_and_detail(string sourceIdeaId)
    {
        var client = _factory.CreateAuthorizedClient();

        var response = await PostWithSourceIdea(client, "bir", sourceIdeaId);

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal(sourceIdeaId, (await Json(response)).GetProperty("sourceIdeaId").GetString());
        var list = await Json(await client.GetAsync("/api/projects"));
        Assert.Equal(sourceIdeaId, Assert.Single(list.EnumerateArray()).GetProperty("sourceIdeaId").GetString());
        Assert.Equal(sourceIdeaId, (await GetProject(client, "bir")).GetProperty("sourceIdeaId").GetString());
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Missing_or_null_source_idea_id_is_returned_as_null(bool sendNull)
    {
        var client = _factory.CreateAuthorizedClient();

        var response = sendNull ? await PostWithSourceIdea(client, "bir", null) : await PostProject(client, "bir");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal(JsonValueKind.Null, (await Json(response)).GetProperty("sourceIdeaId").ValueKind);
        var list = await Json(await client.GetAsync("/api/projects"));
        Assert.Equal(JsonValueKind.Null, Assert.Single(list.EnumerateArray()).GetProperty("sourceIdeaId").ValueKind);
        Assert.Equal(JsonValueKind.Null, (await GetProject(client, "bir")).GetProperty("sourceIdeaId").ValueKind);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("acil müşteri işi")]
    public async Task Duplicate_source_idea_id_returns_existing_project_and_creates_nothing(string? overrideReason)
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);

        var response = await PostWithSourceIdea(client, "iki", "Fikir_1", overrideReason);

        await AssertIdeaHasProject(response, "bir");
        Assert.Equal("bir", ProjectDirs());
        var list = await Json(await client.GetAsync("/api/projects"));
        Assert.Equal("bir", Assert.Single(list.EnumerateArray()).GetProperty("id").GetString());
    }

    [Fact]
    public async Task Duplicate_project_id_is_checked_before_source_idea_id()
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);

        var response = await PostWithSourceIdea(client, "bir", "Fikir_1");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("projectIdTaken", (await Json(response)).GetProperty("rule").GetString());
    }

    [Fact]
    public async Task Source_idea_id_is_case_sensitive()
    {
        var client = _factory.CreateAuthorizedClient();

        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "iki", "fikir_1")).StatusCode);
    }

    [Fact]
    public async Task Stopped_unarchived_project_still_blocks_reusing_its_source_idea_id()
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);
        var project = await WaitForPhase(client, "awaitingDecision", "bir");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(project), false, "Durdur")).StatusCode);
        await WaitForPhase(client, "stopped", "bir");

        var response = await PostWithSourceIdea(client, "iki", "Fikir_1");

        await AssertIdeaHasProject(response, "bir");
    }

    [Fact]
    public async Task Archived_project_does_not_block_reusing_its_source_idea_id()
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);
        await WaitForPhase(client, "awaitingDecision", "bir");
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync("/api/projects/bir")).StatusCode);

        var response = await PostWithSourceIdea(client, "iki", "Fikir_1");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var list = await Json(await client.GetAsync("/api/projects?archived=true"));
        Assert.Equal("Fikir_1", Assert.Single(list.EnumerateArray()).GetProperty("sourceIdeaId").GetString());
    }

    [Theory]
    [InlineData("")]
    [InlineData("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_-0")]
    [InlineData("../x")]
    [InlineData("fikir 1")]
    [InlineData(" Fikir_1")]
    [InlineData("Fikir_1 ")]
    [InlineData("Fikir_1\n")]
    [InlineData("fıkır")]
    public async Task Invalid_source_idea_id_is_400_and_creates_nothing(string sourceIdeaId)
    {
        var client = _factory.CreateAuthorizedClient();

        var response = await PostWithSourceIdea(client, "bir", sourceIdeaId);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("Fikir kimliği geçersiz.", await Error(response));
        Assert.Equal("", ProjectDirs());
        var list = await Json(await client.GetAsync("/api/projects"));
        Assert.Empty(list.EnumerateArray());
    }

    [Fact]
    public async Task Duplicate_source_idea_id_is_checked_before_active_project_limit()
    {
        var client = _factory.CreateAuthorizedClient();
        Assert.Equal(HttpStatusCode.Created, (await PostWithSourceIdea(client, "bir", "Fikir_1")).StatusCode);
        await CreateProject(client, "iki");
        await WaitForPhase(client, "awaitingDecision", "bir");
        await WaitForPhase(client, "awaitingDecision", "iki");

        var response = await PostWithSourceIdea(client, "uc", "Fikir_1");

        await AssertIdeaHasProject(response, "bir");
        Assert.Equal("bir,iki", ProjectDirs());
    }

    [Fact]
    public async Task Concurrent_creates_for_the_same_source_idea_id_open_one_project_one_job_and_one_folder()
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();
        var start = new TaskCompletionSource(TaskCreationOptions.RunContinuationsAsynchronously);

        async Task<HttpResponseMessage> PostWhenReady(string id)
        {
            await start.Task;
            return await PostWithSourceIdea(client, id, "Fikir_1");
        }

        var first = PostWhenReady("bir");
        var second = PostWhenReady("iki");
        start.SetResult();
        var responses = await Task.WhenAll(first, second);

        var created = Assert.Single(responses, r => r.StatusCode == HttpStatusCode.Created);
        var conflict = Assert.Single(responses, r => r.StatusCode == HttpStatusCode.Conflict);
        var projectId = (await Json(created)).GetProperty("id").GetString()!;
        await AssertIdeaHasProject(conflict, projectId);

        var store = _factory.Services.GetRequiredService<IJobStore>();
        Assert.Equal(projectId, Assert.Single(await store.ListProjectsAsync(CancellationToken.None)).Id);
        var firstJob = Assert.Single(await store.ListAsync(null, CancellationToken.None));
        Assert.Equal(projectId, firstJob.ProjectId);
        Assert.Equal(Stage.Research, firstJob.Stage);
        Assert.Equal(projectId, ProjectDirs());
    }

    private static async Task AssertIdeaHasProject(HttpResponseMessage response, string projectId)
    {
        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        var body = await Json(response);
        Assert.Equal("Bu fikirden açılmış bir proje var.", body.GetProperty("error").GetString());
        Assert.Equal("ideaHasProject", body.GetProperty("rule").GetString());
        Assert.Equal(projectId, body.GetProperty("projectId").GetString());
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

    [Fact]
    public async Task Record_failure_on_existing_empty_folder_leaves_the_folder_and_names_it()
    {
        _factory.WrapStore = inner => new CreateProjectOverrideStore(inner, () => throw new InvalidOperationException("CANARY-kayit-hatasi"));
        var client = _factory.CreateAuthorizedClient();
        var dir = Path.Combine(ProjectsRoot, "bos-klasor");
        Directory.CreateDirectory(dir);

        var response = await PostProject(client, "bos-klasor");

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        var error = await Error(response);
        Assert.Equal("Proje kaydı yazılamadı. Proje klasörü yarım kaldı ve yerinde bırakıldı: bos-klasor. "
            + "Aynı kimlikle yeniden denemeden önce klasörü kendin kaldır.", error);
        Assert.DoesNotContain(ProjectsRoot, error);
        Assert.DoesNotContain("CANARY-", error);
        Assert.True(Directory.Exists(Path.Combine(dir, ".git")), "Klasör silinmemeli.");
        Assert.True(File.Exists(Path.Combine(dir, "AGENTS.md")));
    }

    [Fact]
    public async Task Scaffold_failure_in_a_new_folder_leaves_the_folder_and_names_it()
    {
        _factory.Git = new FakeGitClient { FailWhen = method => method == nameof(IGitClient.CommitAllAsync) };
        var client = _factory.CreateAuthorizedClient();
        var dir = Path.Combine(ProjectsRoot, "yeni-klasor");

        var response = await PostProject(client, "yeni-klasor");

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        var error = await Error(response);
        Assert.StartsWith("Proje klasörü kurulamadı: sahte hata. ", error);
        Assert.Contains("yerinde bırakıldı: yeni-klasor.", error);
        Assert.DoesNotContain(ProjectsRoot, error);
        Assert.True(File.Exists(Path.Combine(dir, "AGENTS.md")), "Klasör silinmemeli.");
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync("/api/projects/yeni-klasor")).StatusCode);

        var again = await PostProject(client, "yeni-klasor");

        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal("Proje klasörü zaten var.", await Error(again));
        Assert.True(File.Exists(Path.Combine(dir, "AGENTS.md")));
    }

    // ---- #8 madde 3: kurulumun ilk commit'i korumalı yola ya da süreç kapsama hatasına takılırsa ----

    private static Exception SkeletonCommitError(string kind) => kind == "korumali-yol"
        ? new ProtectedPathStagedException([".env.production"])
        : new ProcessContainmentException(ChildProcessJob.ContainmentFailedMessage);

    /// <summary>Sahte git istemcisi yalnız iskelet commit'inde verilen istisnayı atar: hata kurulumun içinden çıkar.</summary>
    private FakeGitClient FailSkeletonCommitWith(string kind)
    {
        var git = new FakeGitClient
        {
            CommitError = message => message == ProjectScaffolder.SkeletonCommitMessage ? SkeletonCommitError(kind) : null,
        };
        _factory.Git = git;
        return git;
    }

    /// <summary>500, Türkçe ileti ve klasör adı; tam yol sızmaz, kayıt oluşmaz, klasör silinmez.</summary>
    private async Task AssertScaffoldFailureIsReported(string kind, string id, string detail)
    {
        FailSkeletonCommitWith(kind);
        var client = _factory.CreateAuthorizedClient();
        var dir = Path.Combine(ProjectsRoot, id);

        var response = await PostProject(client, id);

        Assert.Equal(HttpStatusCode.InternalServerError, response.StatusCode);
        var error = await Error(response);
        Assert.StartsWith($"Proje klasörü kurulamadı: {detail}. ", error);
        Assert.EndsWith($"Proje klasörü yarım kaldı ve yerinde bırakıldı: {id}. Aynı kimlikle yeniden denemeden önce klasörü kendin kaldır.", error);
        Assert.DoesNotContain(ProjectsRoot, error);
        Assert.True(File.Exists(Path.Combine(dir, "AGENTS.md")), "Klasör silinmemeli.");
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync($"/api/projects/{id}")).StatusCode);
        Assert.Equal(0, (await Json(await client.GetAsync("/api/projects"))).GetArrayLength());
    }

    [Fact]
    public Task Protected_path_on_the_skeleton_commit_is_500_with_turkish_message_and_leaves_the_folder() =>
        AssertScaffoldFailureIsReported("korumali-yol", "korumali", "Korumalı dosya commit'e giremez: .env.production");

    [Fact]
    public Task Process_containment_failure_on_the_skeleton_commit_is_500_with_turkish_message_and_leaves_the_folder() =>
        AssertScaffoldFailureIsReported("surec-kapsama", "kapsanmayan", "Süreç köprünün Job Object'ine eklenemedi ve durduruldu");

    [Theory]
    [InlineData("korumali-yol")]
    [InlineData("surec-kapsama")]
    public async Task Scaffold_failure_queues_no_job_and_the_next_project_is_the_first_run(string kind)
    {
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var git = FailSkeletonCommitWith(kind);
        var client = _factory.CreateAuthorizedClient();
        var store = _factory.Services.GetRequiredService<IJobStore>();

        var failed = await PostProject(client, "yarim");

        Assert.Equal(HttpStatusCode.InternalServerError, failed.StatusCode);
        Assert.Empty(await store.ListAsync(null, CancellationToken.None));
        Assert.Empty(await store.ListByStatusAsync(JobStatus.Queued, CancellationToken.None));

        // Kuyruk boş kaldı: sonraki projenin ilk işi, işçinin aldığı ilk ve tek iştir.
        git.CommitError = null;
        var created = await CreateProject(client, "sonraki");
        var deadline = DateTime.UtcNow.AddSeconds(10);
        while (_factory.Runner.Running == 0)
        {
            Assert.True(DateTime.UtcNow < deadline, "Koşu başlamadı.");
            await Task.Delay(20);
        }
        var job = Assert.Single(await store.ListAsync(null, CancellationToken.None));
        Assert.Equal(LatestJobId(created), job.Id);
        Assert.Equal("sonraki", job.ProjectId);
        var spec = Assert.Single(_factory.Runner.Specs);
        Assert.Equal(Path.Combine(ProjectsRoot, "sonraki"), spec.WorkingDirectory);
    }

    [Fact]
    public async Task Id_taken_at_record_time_leaves_the_folder_and_names_it()
    {
        _factory.WrapStore = inner => new CreateProjectOverrideStore(inner, () => null);
        var client = _factory.CreateAuthorizedClient();
        var dir = Path.Combine(ProjectsRoot, "alinmis");

        var response = await PostProject(client, "alinmis");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        var body = await Json(response);
        Assert.Equal("projectIdTaken", body.GetProperty("rule").GetString());
        Assert.Equal("Bu kimlikle bir proje zaten var. Proje klasörü yarım kaldı ve yerinde bırakıldı: alinmis. "
            + "Aynı kimlikle yeniden denemeden önce klasörü kendin kaldır.", body.GetProperty("error").GetString());
        Assert.True(Directory.Exists(Path.Combine(dir, ".git")), "Klasör silinmemeli.");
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
        Assert.Equal(["flutter pub get: geçti", "flutter analyze: geçti", "flutter test: geçti", "flutter build apk --debug: geçti"],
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

    /// <summary>
    /// Proje <paramref name="gate"/> kapısına gelene dek bekler; kapı, aşama, evre ya da işlerin durumu değiştikçe süre yenilenir
    /// (<see cref="ProgressWait"/>).
    /// </summary>
    private static Task<JsonElement> WaitForGate(HttpClient client, string gate, string id) =>
        ProgressWait.UntilAsync(
            () => GetProject(client, id),
            project => project.GetProperty("gate").GetString() == gate,
            Progress,
            project => $"Proje {gate} kapısına gelmedi: {project}");

    /// <summary>Projenin ilerleme izi: kapı, aşama, evre ve her işin kimliği ile durumu.</summary>
    private static string Progress(JsonElement project) =>
        string.Join("|", project.GetProperty("gate").GetRawText(), project.GetProperty("stage").GetRawText(),
            project.GetProperty("phase").GetRawText(),
            string.Join(",", project.GetProperty("jobs").EnumerateArray()
                .Select(j => j.GetProperty("id").GetRawText() + ":" + j.GetProperty("status").GetRawText())));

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
    public async Task Rejected_plan_stops_project_and_opens_no_spec_job()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var atScope = await WaitForGate(client, "kapsam", "fatura-takip");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atScope), true)).StatusCode);
        var atPlan = await WaitForGate(client, "plan", "fatura-takip");

        var reject = await Decide(client, LatestJobId(atPlan), false, "mimari ağır");
        var stopped = await WaitForPhase(client, "stopped");

        Assert.Equal(HttpStatusCode.OK, reject.StatusCode);
        Assert.Equal(JsonValueKind.Null, stopped.GetProperty("gate").ValueKind);
        Assert.Equal(["research", "scope", "plan"],
            stopped.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));
        var plan = stopped.GetProperty("jobs")[2];
        Assert.Equal("rejected", plan.GetProperty("status").GetString());
        Assert.Equal("mimari ağır", plan.GetProperty("decisionNote").GetString());
    }

    [Fact]
    public async Task Rejected_merge_stops_project_and_leaves_the_work_only_on_its_branch()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var atReview = await ApproveUntilReview(client);
        var branch = atReview.GetProperty("branch").GetString()!;

        var reject = await Decide(client, LatestJobId(atReview), false, "ekran yanlış");
        var stopped = await WaitForPhase(client, "stopped");

        Assert.Equal(HttpStatusCode.OK, reject.StatusCode);
        Assert.Equal(JsonValueKind.Null, stopped.GetProperty("gate").ValueKind);
        Assert.Equal(["research", "scope", "plan", "spec", "develop", "verify", "review"],
            stopped.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));
        var review = stopped.GetProperty("jobs")[6];
        Assert.Equal("rejected", review.GetProperty("status").GetString());
        Assert.Equal("ekran yanlış", review.GetProperty("decisionNote").GetString());

        var dir = Path.Combine(ProjectsRoot, "fatura-takip");
        Assert.DoesNotContain("lib/ozellik.dart", GitRaw.Run(dir, "ls-tree", "-r", "--name-only", "main").Split('\n'));
        Assert.Equal(branch, GitRaw.Run(dir, "branch", "--list", "--format=%(refname:short)", "ozellik/*").Trim());
        Assert.Equal("void main() {}\n", GitRaw.Run(dir, "show", $"{branch}:lib/ozellik.dart"));
    }

    [Fact]
    public async Task Scope_approval_is_kept_when_the_next_job_cannot_be_created()
    {
        _factory.WrapStore = inner => new FailingNextStore(inner);
        var client = _factory.CreateAuthorizedClient();
        var store = (FailingNextStore)_factory.Services.GetRequiredService<IJobStore>();
        await CreateProject(client);
        var scopeJob = LatestJobId(await WaitForGate(client, "kapsam", "fatura-takip"));
        store.Failing = true;

        var approve = await Decide(client, scopeJob, true, "devam");

        // Zincir yanıttan önce ilerletilir: sayaç, işin denenip düştüğünü gösterir.
        Assert.Equal(HttpStatusCode.OK, approve.StatusCode);
        Assert.Equal(1, store.FailedCalls);
        await AssertScopeApprovedWithoutNextJob(client);

        var again = await Decide(client, scopeJob, true, "devam");

        Assert.Equal(HttpStatusCode.Conflict, again.StatusCode);
        Assert.Equal(1, store.FailedCalls);
        await AssertScopeApprovedWithoutNextJob(client);
    }

    private static async Task AssertScopeApprovedWithoutNextJob(HttpClient client)
    {
        var project = await GetProject(client);
        Assert.Equal("working", project.GetProperty("phase").GetString());
        Assert.Equal(["research", "scope"], project.GetProperty("jobs").EnumerateArray().Select(j => j.GetProperty("stage").GetString()));
        var scope = project.GetProperty("jobs")[1];
        Assert.Equal("approved", scope.GetProperty("status").GetString());
        Assert.Equal("devam", scope.GetProperty("decisionNote").GetString());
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

    // ---- K5 Görev 7: yol haritası, istekler, kullanım ----

    private const string TwoItemPlan = """
        # Mimari

        ## Teknoloji
        - Flutter.

        ## Kararlar
        - Tek ekran: ilk dilim için yeterli.

        # Yol haritası

        ## Özellikler
        1. İlk ekran: Uygulama açılınca ilk ekran görünür.
        2. İkinci ekran: Listeye geçiş.
        """;

    /// <summary>Sonuç satırı ölçüm taşır; köprü bunu işin <c>usage</c> alanına yazar.</summary>
    private static IReadOnlyList<string> UsageLines(string result, long input, long output, decimal cost) =>
    [
        JsonSerializer.Serialize(new { type = "system", subtype = "init", session_id = "oturum-sahte" }),
        JsonSerializer.Serialize(new
        {
            type = "result",
            subtype = "success",
            is_error = false,
            result,
            session_id = "oturum-sahte",
            total_cost_usd = cost,
            duration_ms = 1000,
            num_turns = 2,
            usage = new { input_tokens = input, output_tokens = output, cache_read_input_tokens = 5, cache_creation_input_tokens = 7 },
        }),
    ];

    private static Task<HttpResponseMessage> PostRequest(HttpClient client, string text, int? refSeq = null, string? overrideReason = null,
        string id = "fatura-takip") =>
        client.PostAsJsonAsync($"/api/projects/{id}/requests", new { text, refSeq, overrideReason });

    /// <summary>Tek maddelik projeyi birleştirir; sonra gelen <c>spec</c> işleri tutulur (zincir kendiliğinden koşmasın).</summary>
    private async Task<(HttpClient Client, TaskCompletionSource Hold)> MergedProject(string id = "fatura-takip")
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, id);
        var atReview = await ApproveUntilReview(client, id);
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atReview), true)).StatusCode);
        await WaitForPhase(client, "merged", id);
        var hold = new TaskCompletionSource();
        _factory.Runner.Script = spec => FakeAgentRunner.RoleOf(spec) == "mimar-gorev.md"
            ? new RunScript(FakeAgentRunner.ResultLines(OneTask), HoldAfterFirstLine: hold.Task)
            : WriteFileInDevelop(spec);
        return (client, hold);
    }

    private static IEnumerable<JsonElement> SpecJobs(JsonElement project) =>
        project.GetProperty("jobs").EnumerateArray().Where(j => j.GetProperty("stage").GetString() == "spec");

    [Fact]
    public async Task K4_fields_stay_in_list_and_detail_with_the_same_names_and_types()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var detail = await WaitForPhase(client, "awaitingDecision");
        var summary = (await Json(await client.GetAsync("/api/projects"))).EnumerateArray().Single();

        var strings = new[] { "id", "name", "idea", "createdAt", "phase", "stage", "gate", "lastEventAt" };
        foreach (var item in new[] { summary, detail })
        {
            foreach (var name in strings)
            {
                Assert.Equal(JsonValueKind.String, item.GetProperty(name).ValueKind);
            }
            Assert.Equal(JsonValueKind.Null, item.GetProperty("archivedAt").ValueKind);
            Assert.Equal(JsonValueKind.Null, item.GetProperty("branch").ValueKind);
            Assert.Equal(JsonValueKind.Object, item.GetProperty("lastActivity").ValueKind);
            foreach (var name in new[] { "agent", "type", "text", "ts", "stage" })
            {
                Assert.Equal(JsonValueKind.String, item.GetProperty("lastActivity").GetProperty(name).ValueKind);
            }
        }
        Assert.Equal(JsonValueKind.Array, detail.GetProperty("jobs").ValueKind);
        var job = detail.GetProperty("jobs")[0];
        foreach (var name in new[] { "id", "projectId", "stage", "input", "status", "createdAt", "updatedAt" })
        {
            Assert.Equal(JsonValueKind.String, job.GetProperty(name).ValueKind);
        }
        foreach (var name in new[] { "sessionId", "result", "error", "decisionNote" })
        {
            Assert.True(job.TryGetProperty(name, out _), name);
        }
        Assert.Equal("scope", detail.GetProperty("stage").GetString());
        Assert.Equal("kapsam", detail.GetProperty("gate").GetString());
        // K5 alanları eklenmiş; kuruluş aşamasında yol haritası boş.
        Assert.Equal(0, summary.GetProperty("roadmap").GetProperty("total").GetInt32());
        Assert.Equal(JsonValueKind.Null, summary.GetProperty("roadmap").GetProperty("current").ValueKind);
        Assert.False(summary.TryGetProperty("features", out _));
        Assert.Equal(JsonValueKind.Array, detail.GetProperty("features").ValueKind);
    }

    [Fact]
    public async Task Detail_carries_roadmap_features_job_fields_usage_and_events_carry_feature_seq()
    {
        _factory.Runner.Script = spec => FakeAgentRunner.RoleOf(spec) switch
        {
            "mimar-plan.md" => new RunScript(UsageLines(OneItemPlan, 100, 10, 0.5m)),
            "mimar-gorev.md" => new RunScript(UsageLines(OneTask, 200, 20, 0.25m)),
            "gelistirici.md" => new RunScript(UsageLines("Bitti.", 1000, 100, 1.5m), Act: dir =>
            {
                Directory.CreateDirectory(Path.Combine(dir, "lib"));
                File.WriteAllText(Path.Combine(dir, "lib", "ozellik.dart"), "void main() {}\n");
                File.WriteAllText(Path.Combine(dir, "pubspec.yaml"), "name: deneme\ndependencies:\n  uuid: ^4.0.0\n");
            }),
            // Araştırma ve kapsam koşuları ölçüm taşımaz: toplam yalnız ölçülen işlerden gelir.
            "arastirmaci.md" or "sef.md" => new RunScript(FakeAgentRunner.ResultLines("Belge.")),
            _ => WriteFileInDevelop(spec),
        };
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        var atReview = await ApproveUntilReview(client);

        // Birleştirme kapısı: madde koşuyor, kapı üç değerden biri.
        Assert.Equal("birlestirme", atReview.GetProperty("gate").GetString());
        var roadmap = atReview.GetProperty("roadmap");
        Assert.Equal(1, roadmap.GetProperty("total").GetInt32());
        Assert.Equal(0, roadmap.GetProperty("merged").GetInt32());
        Assert.Equal(1, roadmap.GetProperty("current").GetProperty("seq").GetInt32());
        Assert.Equal("İlk ekran", roadmap.GetProperty("current").GetProperty("title").GetString());
        Assert.Equal("feature", roadmap.GetProperty("current").GetProperty("kind").GetString());
        var listed = (await Json(await client.GetAsync("/api/projects"))).EnumerateArray().Single();
        Assert.Equal(roadmap.ToString(), listed.GetProperty("roadmap").ToString());

        var feature = Assert.Single(atReview.GetProperty("features").EnumerateArray());
        Assert.Equal(1, feature.GetProperty("seq").GetInt32());
        Assert.Equal("feature", feature.GetProperty("kind").GetString());
        Assert.Equal("İlk ekran", feature.GetProperty("title").GetString());
        Assert.Equal("Uygulama açılınca ilk ekran görünür.", feature.GetProperty("summary").GetString());
        Assert.Equal(JsonValueKind.Null, feature.GetProperty("refSeq").ValueKind);
        Assert.Equal("active", feature.GetProperty("state").GetString());

        // Her işte yeni alanlar var; kuruluş işleri maddesiz.
        var jobs = atReview.GetProperty("jobs").EnumerateArray().ToList();
        foreach (var job in jobs)
        {
            foreach (var name in new[] { "featureSeq", "reason", "note", "branch", "model", "usage", "quality" })
            {
                Assert.True(job.TryGetProperty(name, out _), name);
            }
        }
        Assert.Equal(JsonValueKind.Null, jobs[0].GetProperty("featureSeq").ValueKind);
        Assert.Equal("initial", jobs[0].GetProperty("reason").GetString());
        var develop = jobs.Single(j => j.GetProperty("stage").GetString() == "develop");
        Assert.Equal(1, develop.GetProperty("featureSeq").GetInt32());
        Assert.Equal(1000, develop.GetProperty("usage").GetProperty("inputTokens").GetInt64());
        var review = jobs.Single(j => j.GetProperty("stage").GetString() == "review");
        Assert.Equal(JsonValueKind.Object, review.GetProperty("quality").ValueKind);

        // Kullanım: ajan = aşamanın ajanı (plan ve spec → mimar); ölçümü olmayan işler (kopru, sef...) toplamı bozmaz.
        var usage = atReview.GetProperty("usage");
        var byAgent = usage.GetProperty("byAgent");
        var mimar = byAgent.GetProperty("mimar");
        Assert.Equal(300, mimar.GetProperty("inputTokens").GetInt64());
        Assert.Equal(30, mimar.GetProperty("outputTokens").GetInt64());
        Assert.Equal(10, mimar.GetProperty("cacheReadTokens").GetInt64());
        Assert.Equal(14, mimar.GetProperty("cacheWriteTokens").GetInt64());
        Assert.Equal(0.75m, mimar.GetProperty("costUsd").GetDecimal());
        Assert.Equal(2000, mimar.GetProperty("durationMs").GetInt64());
        Assert.Equal(4, mimar.GetProperty("turns").GetInt32());
        Assert.False(mimar.TryGetProperty("model", out _));
        Assert.Equal(1000, byAgent.GetProperty("gelistirici").GetProperty("inputTokens").GetInt64());
        Assert.False(byAgent.TryGetProperty("kopru", out _));
        var total = usage.GetProperty("total");
        Assert.Equal(1300, total.GetProperty("inputTokens").GetInt64());
        Assert.Equal(2.25m, total.GetProperty("costUsd").GetDecimal());
        Assert.False(total.TryGetProperty("model", out _));

        // Olaylar: kuruluş olaylarında featureSeq null, madde işlerinde 1.
        var events = await ReadProjectEvents(client, "fatura-takip", r => IsGate(r, "birlestirme") && r.Stage == "review");
        Assert.All(events.Where(r => r.Stage is "research" or "scope" or "plan"), r =>
            Assert.Equal(JsonValueKind.Null, r.Data.GetProperty("featureSeq").ValueKind));
        Assert.All(events.Where(r => r.Stage is "spec" or "develop" or "verify" or "review"), r =>
            Assert.Equal(1, r.Data.GetProperty("featureSeq").GetInt32()));

        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atReview), true)).StatusCode);
        var merged = await WaitForPhase(client, "merged");
        Assert.Equal(1, merged.GetProperty("roadmap").GetProperty("merged").GetInt32());
        Assert.Equal(JsonValueKind.Null, merged.GetProperty("roadmap").GetProperty("current").ValueKind);
        Assert.Equal("merged", merged.GetProperty("features")[0].GetProperty("state").GetString());
    }

    [Fact]
    public async Task Usage_is_zero_without_measurements()
    {
        _factory.Runner.Script = _ => new RunScript(FakeAgentRunner.ResultLines("Belge."));
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);

        var detail = await WaitForPhase(client, "awaitingDecision");

        Assert.Equal(0, detail.GetProperty("usage").GetProperty("total").GetProperty("inputTokens").GetInt64());
        Assert.Equal(0, detail.GetProperty("usage").GetProperty("total").GetProperty("costUsd").GetDecimal());
        // Ölçüm satırı olmayan koşu sıfır kullanım yazar; ajan satırı yine toplamı bozmaz.
        Assert.All(detail.GetProperty("usage").GetProperty("byAgent").EnumerateObject(), a =>
            Assert.Equal(0, a.Value.GetProperty("inputTokens").GetInt64() + a.Value.GetProperty("turns").GetInt32()));
    }

    [Fact]
    public async Task Request_on_a_merged_project_adds_an_item_and_opens_one_spec_job()
    {
        var (client, _) = await MergedProject();

        var response = await PostRequest(client, "  Bildirimleri kapatma ayarı ekle  ");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var item = await Json(response);
        Assert.Equal(2, item.GetProperty("seq").GetInt32());
        Assert.Equal("request", item.GetProperty("kind").GetString());
        Assert.Equal("Bildirimleri kapatma ayarı ekle", item.GetProperty("title").GetString());
        Assert.Equal("Bildirimleri kapatma ayarı ekle", item.GetProperty("summary").GetString());
        Assert.Equal(JsonValueKind.Null, item.GetProperty("refSeq").ValueKind);
        var project = await GetProject(client);
        Assert.Equal("working", project.GetProperty("phase").GetString());
        var spec = SpecJobs(project).Last();
        Assert.Equal(2, spec.GetProperty("featureSeq").GetInt32());
        Assert.Equal(2, SpecJobs(project).Count());
        Assert.Equal(2, project.GetProperty("roadmap").GetProperty("total").GetInt32());
        Assert.Equal(1, project.GetProperty("roadmap").GetProperty("merged").GetInt32());
        Assert.Equal(2, project.GetProperty("roadmap").GetProperty("current").GetProperty("seq").GetInt32());
    }

    [Fact]
    public async Task Fix_request_needs_a_merged_item_and_goes_by_kind_fix()
    {
        var (client, _) = await MergedProject();

        var bad = await PostRequest(client, "Düzelt", refSeq: 99);
        var fix = await PostRequest(client, "İlk ekran açılışta takılıyor", refSeq: 1);

        Assert.Equal(HttpStatusCode.BadRequest, bad.StatusCode);
        Assert.Equal("Düzeltme yalnız birleşmiş bir iş için istenebilir.", await Error(bad));
        Assert.Equal(HttpStatusCode.Created, fix.StatusCode);
        var item = await Json(fix);
        Assert.Equal("fix", item.GetProperty("kind").GetString());
        Assert.Equal(1, item.GetProperty("refSeq").GetInt32());
        Assert.Single((await GetProject(client)).GetProperty("features").EnumerateArray().Where(f => f.GetProperty("kind").GetString() == "fix"));
    }

    [Fact]
    public async Task Fix_request_on_an_unmerged_item_is_400()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await ApproveUntilReview(client);

        var response = await PostRequest(client, "Düzelt", refSeq: 1);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("Düzeltme yalnız birleşmiş bir iş için istenebilir.", await Error(response));
    }

    [Fact]
    public async Task Request_text_is_trimmed_and_limited_to_1_to_500_characters()
    {
        var (client, _) = await MergedProject();

        var empty = await PostRequest(client, "   ");
        var missing = await client.PostAsJsonAsync("/api/projects/fatura-takip/requests", new { });
        var tooLong = await PostRequest(client, new string('ş', 501));
        var padded = await PostRequest(client, " " + new string('ş', 500) + " ");
        var unknown = await PostRequest(client, "x", id: "yok");

        Assert.Equal(HttpStatusCode.BadRequest, empty.StatusCode);
        Assert.Equal("İstek metni boş olamaz.", await Error(empty));
        Assert.Equal("İstek metni boş olamaz.", await Error(missing));
        Assert.Equal(HttpStatusCode.BadRequest, tooLong.StatusCode);
        Assert.Equal("İstek metni en çok 500 karakter olabilir.", await Error(tooLong));
        Assert.Equal(HttpStatusCode.Created, padded.StatusCode);
        Assert.Equal(500, (await Json(padded)).GetProperty("summary").GetString()!.Length);
        Assert.Equal(HttpStatusCode.NotFound, unknown.StatusCode);
        Assert.Single((await GetProject(client)).GetProperty("features").EnumerateArray().Where(f => f.GetProperty("seq").GetInt32() > 1));
    }

    [Theory]
    [InlineData("Bildirimleri kapatma ayarı ekle lütfen şimdi acilen", "Bildirimleri kapatma ayarı ekle lütfen…")]
    [InlineData("Kısa  istek\nikinci satır", "Kısa istek ikinci satır")]
    [InlineData("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa…")]
    [InlineData("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa kalan", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa…")]
    [InlineData("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa")]
    public async Task Request_title_is_the_first_40_characters_without_cutting_a_word(string text, string title)
    {
        var (client, _) = await MergedProject();

        var response = await PostRequest(client, text);

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var item = await Json(response);
        Assert.Equal(title, item.GetProperty("title").GetString());
        Assert.Equal(text.Trim(), item.GetProperty("summary").GetString());
    }

    [Fact]
    public async Task Request_before_plan_approval_is_409_and_after_stop_or_archive_is_409()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client, "once");
        await WaitForGate(client, "kapsam", "once");
        var early = await PostRequest(client, "Erken istek", id: "once");
        Assert.Equal(HttpStatusCode.Conflict, early.StatusCode);
        Assert.Equal("Yol haritası henüz onaylanmadı.", await Error(early));

        // Kapsam reddedilince proje durur.
        await CreateProject(client, "durdu");
        var atScope = await WaitForGate(client, "kapsam", "durdu");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atScope), false, "olmaz")).StatusCode);
        await WaitForPhase(client, "stopped", "durdu");
        var stopped = await PostRequest(client, "İstek", id: "durdu");
        Assert.Equal(HttpStatusCode.Conflict, stopped.StatusCode);
        Assert.Equal("Bu proje durduruldu.", await Error(stopped));
        Assert.Empty((await GetProject(client, "durdu")).GetProperty("features").EnumerateArray());
    }

    [Fact]
    public async Task Request_on_an_archived_project_is_409()
    {
        var (client, _) = await MergedProject();
        Assert.Equal(HttpStatusCode.NoContent, (await client.DeleteAsync("/api/projects/fatura-takip")).StatusCode);

        var response = await PostRequest(client, "İstek");

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Bu proje durduruldu.", await Error(response));
    }

    [Fact]
    public async Task Request_on_a_merged_project_is_409_at_the_active_limit_and_override_records_a_user_event()
    {
        var (client, _) = await MergedProject();
        await CreateProject(client, "ikinci");
        await CreateProject(client, "ucuncu");

        var refused = await PostRequest(client, "İstek");

        Assert.Equal(HttpStatusCode.Conflict, refused.StatusCode);
        var body = await Json(refused);
        Assert.Equal("En çok 2 aktif proje olabilir.", body.GetProperty("error").GetString());
        Assert.Equal("activeProjects", body.GetProperty("rule").GetString());
        Assert.Equal(["ikinci", "ucuncu"], body.GetProperty("active").EnumerateArray().Select(a => a.GetProperty("id").GetString()).Order());
        var untouched = await GetProject(client);
        Assert.Equal("merged", untouched.GetProperty("phase").GetString());
        Assert.Single(untouched.GetProperty("features").EnumerateArray());

        var blank = await PostRequest(client, "İstek", overrideReason: "  ");
        Assert.Equal(HttpStatusCode.Conflict, blank.StatusCode);
        var tooLong = await PostRequest(client, "İstek", overrideReason: new string('x', 501));
        Assert.Equal(HttpStatusCode.BadRequest, tooLong.StatusCode);

        var allowed = await PostRequest(client, "İstek", overrideReason: " acil müşteri talebi ");
        Assert.Equal(HttpStatusCode.Created, allowed.StatusCode);
        var project = await GetProject(client);
        Assert.Equal("working", project.GetProperty("phase").GetString());
        var mergeJobId = project.GetProperty("jobs").EnumerateArray().Single(j => j.GetProperty("stage").GetString() == "merge").GetProperty("id").GetGuid();
        var events = await _factory.Services.GetRequiredService<IJobStore>().ReadEventsAsync(mergeJobId, 0, CancellationToken.None);
        var recorded = Assert.Single(events, e => e.Text.StartsWith("Sınır aşıldı"));
        Assert.Equal("kullanici", recorded.Agent);
        Assert.Equal("Sınır aşıldı: acil müşteri talebi", recorded.Text);
    }

    [Fact]
    public async Task Request_on_a_working_project_does_not_need_the_limit_and_adds_only_the_item()
    {
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await ApproveUntilReview(client);
        await CreateProject(client, "ikinci");

        var response = await PostRequest(client, "Sonraya kalsın");

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var project = await GetProject(client);
        Assert.Equal("awaitingDecision", project.GetProperty("phase").GetString());
        Assert.Single(SpecJobs(project));
        Assert.Equal(2, project.GetProperty("features").GetArrayLength());
    }

    [Fact]
    public async Task Two_concurrent_requests_add_two_items_and_open_a_single_spec_job()
    {
        var (client, _) = await MergedProject();

        var responses = await Task.WhenAll(PostRequest(client, "Birinci istek"), PostRequest(client, "İkinci istek"));

        Assert.All(responses, r => Assert.Equal(HttpStatusCode.Created, r.StatusCode));
        var seqs = (await Task.WhenAll(responses.Select(Json))).Select(i => i.GetProperty("seq").GetInt32()).Order().ToList();
        Assert.Equal([2, 3], seqs);
        var project = await GetProject(client);
        Assert.Equal(2, SpecJobs(project).Count());
        Assert.Equal(3, project.GetProperty("features").GetArrayLength());
    }

    [Fact]
    public async Task Drop_removes_a_pending_item_and_refuses_started_merged_unknown_and_unapproved()
    {
        var hold = new TaskCompletionSource();
        _factory.Runner.Script = spec => FakeAgentRunner.RoleOf(spec) switch
        {
            "mimar-plan.md" => new RunScript(FakeAgentRunner.ResultLines(TwoItemPlan)),
            "mimar-gorev.md" => new RunScript(FakeAgentRunner.ResultLines(OneTask), HoldAfterFirstLine: hold.Task),
            _ => WriteFileInDevelop(spec),
        };
        var client = _factory.CreateAuthorizedClient();
        await CreateProject(client);
        await WaitForGate(client, "kapsam", "fatura-takip");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client)), true)).StatusCode);
        var atPlan = await WaitForGate(client, "plan", "fatura-takip");

        var unapproved = await client.DeleteAsync("/api/projects/fatura-takip/features/2");
        Assert.Equal(HttpStatusCode.Conflict, unapproved.StatusCode);
        Assert.Equal("Yol haritası henüz onaylanmadı.", await Error(unapproved));

        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(atPlan), true)).StatusCode);
        var started = await client.DeleteAsync("/api/projects/fatura-takip/features/1");
        Assert.Equal(HttpStatusCode.Conflict, started.StatusCode);
        Assert.Equal("Başlamış iş yol haritasından çıkarılamaz.", await Error(started));

        var dropped = await client.DeleteAsync("/api/projects/fatura-takip/features/2");
        Assert.Equal(HttpStatusCode.NoContent, dropped.StatusCode);
        var project = await GetProject(client);
        Assert.Equal("dropped", project.GetProperty("features")[1].GetProperty("state").GetString());
        Assert.Equal(1, project.GetProperty("roadmap").GetProperty("total").GetInt32());
        Assert.Equal(1, project.GetProperty("roadmap").GetProperty("current").GetProperty("seq").GetInt32());

        foreach (var seq in new[] { 2, 99 })
        {
            var gone = await client.DeleteAsync($"/api/projects/fatura-takip/features/{seq}");
            Assert.Equal(HttpStatusCode.NotFound, gone.StatusCode);
            Assert.Equal("Yol haritasında böyle bir iş yok.", await Error(gone));
        }
        Assert.Equal(HttpStatusCode.NotFound, (await client.DeleteAsync("/api/projects/yok/features/1")).StatusCode);

        // Çıkarılan madde birleşmeden proje biter: zincir ona hiç gelmez.
        hold.SetResult();
        await WaitForGate(client, "birlestirme", "fatura-takip");
        Assert.Equal(HttpStatusCode.OK, (await Decide(client, LatestJobId(await GetProject(client)), true)).StatusCode);
        var merged = await WaitForPhase(client, "merged");
        Assert.Single(SpecJobs(merged));
        var mergedDrop = await client.DeleteAsync("/api/projects/fatura-takip/features/1");
        Assert.Equal(HttpStatusCode.Conflict, mergedDrop.StatusCode);
        Assert.Equal("Başlamış iş yol haritasından çıkarılamaz.", await Error(mergedDrop));
    }

    private const string StuckId = "takilan";

    /// <summary>
    /// Planı onaylı proje: <paramref name="items"/> madde ve sırayla verilen işler (son iş projenin son işidir). İşler depoya doğrudan
    /// yazılır; işçi başka bir projenin bekletilen işiyle meşgul tutulur, zincirin açtığı iş sırada kalır. Git sahtedir.
    /// </summary>
    private async Task<(HttpClient Client, IJobStore Store, Job Last)> ProjectWithJobs(int items, params (Stage Stage, JobStatus Status, int Seq)[] steps)
    {
        _factory.Git = new FakeGitClient();
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var client = _factory.CreateAuthorizedClient();
        var store = _factory.Services.GetRequiredService<IJobStore>();
        await CreateProject(client, "bekleyen");
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while ((await store.ListAsync("bekleyen", CancellationToken.None))[0].Status != JobStatus.Running)
        {
            Assert.True(DateTime.UtcNow < deadline, "İşçi başlamadı.");
            await Task.Delay(20);
        }

        Directory.CreateDirectory(Path.Combine(ProjectsRoot, StuckId, ".git"));
        var job = (await store.CreateProjectAsync(StuckId, "Takılan", "fikir", CancellationToken.None))!.Value.FirstJob;
        await MoveTo(store, job, JobStatus.Done);
        job = (await store.CreateNextAsync(job.Id, new NextJob(Stage.Plan, "fikir"), CancellationToken.None))!;
        await MoveTo(store, job, JobStatus.Approved);
        await store.ReplaceRoadmapAsync(StuckId, [.. Enumerable.Range(1, items).Select(i => ($"Madde {i}", "özet"))], CancellationToken.None);
        foreach (var (stage, status, seq) in steps)
        {
            job = (await store.CreateNextAsync(job.Id, new NextJob(stage, "fikir", seq, Branch: $"ozellik/{seq:00}-abcdef12"), CancellationToken.None))!;
            await MoveTo(store, job, status);
        }
        return (client, store, job);
    }

    private static async Task MoveTo(IJobStore store, Job job, JobStatus target)
    {
        JobStatus[] path = target switch
        {
            JobStatus.Queued => [],
            JobStatus.Running => [JobStatus.Running],
            JobStatus.Approved => [JobStatus.Running, JobStatus.WaitingGate, JobStatus.Approved],
            _ => [JobStatus.Running, target],
        };
        var from = JobStatus.Queued;
        foreach (var to in path)
        {
            Assert.NotNull(await store.TryMoveAsync(job.Id, from, to, new JobPatch(), "kopru", EventType.Status, "x", CancellationToken.None));
            from = to;
        }
    }

    private static Task<HttpResponseMessage> Drop(HttpClient client, int seq) => client.DeleteAsync($"/api/projects/{StuckId}/features/{seq}");

    [Theory]
    [InlineData(JobStatus.Failed)]
    [InlineData(JobStatus.Cancelled)]
    public async Task Drop_of_the_stuck_item_opens_exactly_one_spec_job_for_the_next_item(JobStatus status)
    {
        var (client, store, stuck) = await ProjectWithJobs(2, (Stage.Spec, JobStatus.Done, 1), (Stage.Develop, status, 1));
        Assert.Equal("failed", (await GetProject(client, StuckId)).GetProperty("phase").GetString());

        var response = await Drop(client, 1);

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        var jobs = await store.ListAsync(StuckId, CancellationToken.None);
        Assert.Equal((Stage.Spec, 2, JobStatus.Queued), (jobs[0].Stage, jobs[0].FeatureSeq, jobs[0].Status));
        Assert.Equal(5, jobs.Count);
        var project = await GetProject(client, StuckId);
        Assert.Equal("working", project.GetProperty("phase").GetString());
        Assert.Equal("dropped", project.GetProperty("features")[0].GetProperty("state").GetString());

        // Atlanan maddenin işi yeniden denenemez.
        var retry = await client.PostAsync($"/api/jobs/{stuck.Id}/retry", null);
        Assert.Equal(HttpStatusCode.Conflict, retry.StatusCode);
        Assert.Equal(5, (await store.ListAsync(StuckId, CancellationToken.None)).Count);
    }

    [Fact]
    public async Task Drop_of_the_only_item_leaves_the_project_failed_and_a_later_request_moves_it_on()
    {
        var (client, store, stuck) = await ProjectWithJobs(1, (Stage.Develop, JobStatus.Failed, 1));

        Assert.Equal(HttpStatusCode.NoContent, (await Drop(client, 1)).StatusCode);

        Assert.Equal("failed", (await GetProject(client, StuckId)).GetProperty("phase").GetString());
        Assert.Equal(stuck.Id, (await store.ListAsync(StuckId, CancellationToken.None))[0].Id);
        Assert.Equal(HttpStatusCode.Conflict, (await client.PostAsync($"/api/jobs/{stuck.Id}/retry", null)).StatusCode);

        Assert.Equal(HttpStatusCode.Created, (await PostRequest(client, "Yeni istek", id: StuckId)).StatusCode);
        var latest = (await store.ListAsync(StuckId, CancellationToken.None))[0];
        Assert.Equal((Stage.Spec, 2), (latest.Stage, latest.FeatureSeq));
    }

    [Fact]
    public async Task Drop_of_the_last_stuck_item_after_a_merge_finishes_the_project()
    {
        var (client, store, stuck) = await ProjectWithJobs(2, (Stage.Merge, JobStatus.Done, 1), (Stage.Develop, JobStatus.Failed, 2));

        Assert.Equal(HttpStatusCode.NoContent, (await Drop(client, 2)).StatusCode);

        Assert.Equal("merged", (await GetProject(client, StuckId)).GetProperty("phase").GetString());
        Assert.Equal(stuck.Id, (await store.ListAsync(StuckId, CancellationToken.None))[0].Id);
    }

    [Theory]
    [InlineData(Stage.Develop, JobStatus.Queued)]
    [InlineData(Stage.Develop, JobStatus.Running)]
    [InlineData(Stage.Review, JobStatus.WaitingGate)]
    [InlineData(Stage.Merge, JobStatus.Done)]
    public async Task Drop_of_a_queued_running_gated_or_merged_item_is_409(Stage stage, JobStatus status)
    {
        var (client, store, last) = await ProjectWithJobs(2, (stage, status, 1));

        var response = await Drop(client, 1);

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Başlamış iş yol haritasından çıkarılamaz.", await Error(response));
        Assert.Null((await store.ListFeaturesAsync(StuckId, CancellationToken.None))[0].DroppedAt);
        Assert.Equal(last.Id, (await store.ListAsync(StuckId, CancellationToken.None))[0].Id);
    }

    [Theory]
    [InlineData("kirli")]
    [InlineData("deposuz")]
    [InlineData("arsivli")]
    public async Task Drop_of_a_stuck_item_is_409_and_keeps_it_when_the_folder_is_not_ready_or_the_project_is_archived(string kind)
    {
        var (client, store, last) = await ProjectWithJobs(2, (Stage.Develop, JobStatus.Failed, 1));
        var dir = Path.Combine(ProjectsRoot, StuckId);
        var expected = "Başlamış iş yol haritasından çıkarılamaz.";
        switch (kind)
        {
            case "kirli":
                File.WriteAllText(Path.Combine(dir, "yarim.dart"), "x");
                expected = "Proje klasöründe commit edilmemiş değişiklik var. Önce klasörü temizle ya da commit et.";
                break;
            case "deposuz":
                Directory.Delete(Path.Combine(dir, ".git"));
                expected = "Proje klasörü bulunamadı ya da git deposu değil; bilgisayardan bakılmalı.";
                break;
            default:
                Assert.True(await store.ArchiveProjectAsync(StuckId, CancellationToken.None));
                break;
        }

        var response = await Drop(client, 1);

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal(expected, await Error(response));
        Assert.Null((await store.ListFeaturesAsync(StuckId, CancellationToken.None))[0].DroppedAt);
        Assert.Equal(last.Id, (await store.ListAsync(StuckId, CancellationToken.None))[0].Id);
    }

    [Fact]
    public async Task Concurrent_retry_and_drop_of_a_stuck_item_let_only_one_through()
    {
        var (client, store, stuck) = await ProjectWithJobs(2, (Stage.Develop, JobStatus.Failed, 1));

        var responses = await Task.WhenAll(client.PostAsync($"/api/jobs/{stuck.Id}/retry", null), Drop(client, 1));

        var retried = responses[0].StatusCode == HttpStatusCode.Created;
        Assert.Equal(retried ? HttpStatusCode.Conflict : HttpStatusCode.NoContent, responses[1].StatusCode);
        Assert.Equal(retried ? HttpStatusCode.Created : HttpStatusCode.Conflict, responses[0].StatusCode);
        var jobs = await store.ListAsync(StuckId, CancellationToken.None);
        Assert.Equal(4, jobs.Count);
        Assert.Equal(retried ? 1 : 2, jobs[0].FeatureSeq);
    }
}
