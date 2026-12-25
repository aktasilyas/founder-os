using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

namespace FounderOs.Bridge.Tests.Api;

/// <summary>
/// <c>POST /api/jobs/{id}/retry</c> gövdesi ve doğrulama kurtarması (MA-1). İşler depoya doğrudan yazılır ve kuyruğa konmaz;
/// işçi başka bir projenin bekletilen işiyle meşgul tutulur, retry'ın açtığı iş sırada kalır.
/// </summary>
public sealed class RetryEndpointTests : IDisposable
{
    private const string ProjectId = "kurtarma";
    private const string Branch = "ozellik/01-abcdef12";
    private static readonly CancellationToken Ct = CancellationToken.None;

    private readonly BridgeFactory _factory = new() { Git = new FakeGitClient() };
    private readonly HttpClient _client;
    private readonly IJobStore _store;

    public RetryEndpointTests()
    {
        _client = _factory.CreateAuthorizedClient();
        _store = _factory.Services.GetRequiredService<IJobStore>();
        // İşçinin açılış kurtarması (koşan işi düşürür, kuyruğu doldurur, projeleri ilerletir) depoya doğrudan yazılan işlere
        // dokunmasın: başka bir projenin işi koşmaya başlayınca kurtarma bitmiştir. O iş bekletilir, işçi retry'ın açtığı işi almaz.
        _factory.Runner.HoldAfterFirstLine = new TaskCompletionSource().Task;
        var created = _client.PostAsJsonAsync("/api/projects", new { id = "bekleyen", name = "Bekleyen", idea = "fikir" }).GetAwaiter().GetResult();
        Assert.Equal(HttpStatusCode.Created, created.StatusCode);
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (_store.ListAsync("bekleyen", Ct).GetAwaiter().GetResult()[0].Status != JobStatus.Running)
        {
            Assert.True(DateTime.UtcNow < deadline, "İşçi başlamadı.");
            Thread.Sleep(20);
        }
    }

    public void Dispose() => _factory.Dispose();

    private string ProjectDir => Path.Combine(_factory.Settings["Bridge:ProjectsRoot"]!, ProjectId);

    private static async Task<JsonElement> Json(HttpResponseMessage response) =>
        JsonDocument.Parse(await response.Content.ReadAsStringAsync()).RootElement.Clone();

    private static async Task<string> Error(HttpResponseMessage response) => (await Json(response)).GetProperty("error").GetString()!;

    private async Task<Job> Finish(Job job, JobStatus status, QualityVerdict? quality = null)
    {
        await _store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);
        await _store.TryMoveAsync(job.Id, JobStatus.Running, status, new JobPatch(Quality: quality), "kopru", EventType.Status, "y", Ct);
        return (await _store.GetAsync(job.Id, Ct))!;
    }

    /// <summary>
    /// Araştırma, geliştirme, düşen doğrulama, doğrulama düzeltmesi ve yine düşen doğrulama (zincir durur); proje klasörü (yalnız
    /// <c>.git</c>) istenirse açılır.
    /// </summary>
    private async Task<Job> FailedVerify(bool fixable = true, bool repo = true)
    {
        if (repo)
        {
            Directory.CreateDirectory(Path.Combine(ProjectDir, ".git"));
        }
        var job = await Finish((await _store.CreateProjectAsync(ProjectId, "Kurtarma", "fikir", Ct))!.Value.FirstJob, JobStatus.Done);
        var verdict = new QualityVerdict(false, ["test düştü"], fixable);
        job = await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Develop, "fikir", 1, Branch: Branch), Ct))!, JobStatus.Done);
        job = await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Verify, "fikir", 1, Branch: Branch), Ct))!, JobStatus.Failed, verdict);
        job = await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Develop, "fikir", 1, JobReason.VerifyFix, Branch: Branch), Ct))!,
            JobStatus.Done);
        return await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Verify, "fikir", 1, Branch: Branch), Ct))!,
            JobStatus.Failed, verdict);
    }

    /// <summary>Araştırma ve düşen (ya da durdurulan) maddeli geliştirme; proje klasöründe yalnız <c>.git</c> vardır.</summary>
    private async Task<Job> StoppedDevelop(JobReason reason, JobStatus status = JobStatus.Failed, int? seq = 1)
    {
        Directory.CreateDirectory(Path.Combine(ProjectDir, ".git"));
        var job = await Finish((await _store.CreateProjectAsync(ProjectId, "Kurtarma", "fikir", Ct))!.Value.FirstJob, JobStatus.Done);
        return await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Develop, "fikir", seq, reason, "eski not", Branch), Ct))!, status);
    }

    private static (string?, string?, string?, string?) Shape(JsonElement job) =>
        (job.GetProperty("stage").GetString(), job.GetProperty("reason").GetString(), job.GetProperty("note").GetString(),
            job.GetProperty("branch").GetString());

    private Task<HttpResponseMessage> Retry(Guid id, string? body, string mediaType = "application/json") =>
        _client.PostAsync($"/api/jobs/{id}/retry", body is null ? null : new StringContent(body, Encoding.UTF8, mediaType));

    private async Task<int> JobCount() => (await _store.ListAsync(ProjectId, Ct)).Count;

    [Fact]
    public async Task Fixable_failed_verify_returns_to_the_developer_on_the_item_branch_with_the_note()
    {
        var failed = await FailedVerify();

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = "  tarih biçimini düzelt  " });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var job = await Json(response);
        Assert.Equal($"/api/jobs/{job.GetProperty("id").GetGuid()}", response.Headers.Location?.OriginalString);
        Assert.Equal(("develop", "userFix", "tarih biçimini düzelt", Branch, 1),
            (job.GetProperty("stage").GetString(), job.GetProperty("reason").GetString(), job.GetProperty("note").GetString(),
                job.GetProperty("branch").GetString(), job.GetProperty("featureSeq").GetInt32()));
        Assert.Equal(6, await JobCount());
    }

    [Theory]
    [InlineData(null, "application/json")]
    [InlineData("", "application/json")]
    [InlineData("   ", "text/plain")]
    [InlineData("{}", "application/json")]
    [InlineData("{\"note\":null}", "application/json")]
    [InlineData("{\"note\":\"   \"}", "text/plain")]
    public async Task Without_a_note_the_default_note_is_used(string? body, string mediaType)
    {
        var failed = await FailedVerify();

        var response = await Retry(failed.Id, body, mediaType);

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var job = await Json(response);
        Assert.Equal(("develop", "userFix", "Doğrulama iki kez düştü; doğrulama raporundaki hataları düzelt."),
            (job.GetProperty("stage").GetString(), job.GetProperty("reason").GetString(), job.GetProperty("note").GetString()));
    }

    [Theory]
    [InlineData("{not json")]
    [InlineData("{\"note\": 5}")]
    [InlineData("[1, 2]")]
    public async Task Invalid_body_is_400_and_creates_no_job(string body)
    {
        var failed = await FailedVerify();

        var response = await Retry(failed.Id, body);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("İstek gövdesi geçersiz.", await Error(response));
        Assert.Equal(5, await JobCount());
    }

    [Fact]
    public async Task Body_read_rejected_with_413_creates_no_job()
    {
        var failed = await FailedVerify();
        using var body = new OversizedBodyStream();

        var context = await _factory.Server.SendAsync(http =>
        {
            http.Request.Method = HttpMethods.Post;
            http.Request.Path = $"/api/jobs/{failed.Id}/retry";
            http.Request.Headers.Authorization = _client.DefaultRequestHeaders.Authorization!.ToString();
            http.Request.Body = body;
        });

        Assert.Equal(StatusCodes.Status413PayloadTooLarge, context.Response.StatusCode);
        using var json = await JsonDocument.ParseAsync(context.Response.Body);
        Assert.Equal("İstek gövdesi çok büyük.", json.RootElement.GetProperty("error").GetString());
        Assert.Equal(5, await JobCount());
    }

    private sealed class OversizedBodyStream : MemoryStream
    {
        public override ValueTask<int> ReadAsync(Memory<byte> buffer, CancellationToken cancellationToken = default) =>
            ValueTask.FromException<int>(new BadHttpRequestException("Request body too large.", StatusCodes.Status413PayloadTooLarge));
    }

    [Fact]
    public async Task Note_over_2000_characters_is_400_and_2000_is_accepted()
    {
        var failed = await FailedVerify();

        var tooLong = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = new string('a', 2001) });
        Assert.Equal(HttpStatusCode.BadRequest, tooLong.StatusCode);
        Assert.Equal("Not en çok 2000 karakter olabilir.", await Error(tooLong));
        Assert.Equal(5, await JobCount());

        // Kırpma sınırdan önce: 2000 karakter ve çevresindeki boşluklar kabul edilir.
        var atLimit = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = $"  {new string('a', 2000)}  " });
        Assert.Equal(HttpStatusCode.Created, atLimit.StatusCode);
        Assert.Equal(2000, (await Json(atLimit)).GetProperty("note").GetString()!.Length);
    }

    [Fact]
    public async Task Non_fixable_failed_verify_repeats_verify_and_ignores_the_note()
    {
        var failed = await FailedVerify(fixable: false);

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = "yok sayılır" });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var job = await Json(response);
        Assert.Equal(("verify", "initial", Branch), (job.GetProperty("stage").GetString(), job.GetProperty("reason").GetString(),
            job.GetProperty("branch").GetString()));
        Assert.True(job.GetProperty("note").ValueKind == JsonValueKind.Null || job.GetProperty("note").GetString() != "yok sayılır");
    }

    [Theory]
    [InlineData(JobReason.Initial)]
    [InlineData(JobReason.VerifyFix)]
    [InlineData(JobReason.ReviewFix)]
    public async Task Failed_develop_with_a_note_is_201_and_a_user_fix_on_the_same_branch(JobReason reason)
    {
        var failed = await StoppedDevelop(reason);

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = "  tarih biçimini düzelt  " });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal(("develop", "userFix", "tarih biçimini düzelt", Branch), Shape(await Json(response)));
        Assert.Equal(3, await JobCount());
    }

    [Theory]
    [InlineData(JobReason.Initial, "initial")]
    [InlineData(JobReason.VerifyFix, "verifyFix")]
    [InlineData(JobReason.ReviewFix, "reviewFix")]
    public async Task Failed_develop_without_a_note_is_repeated_as_before(JobReason reason, string name)
    {
        var failed = await StoppedDevelop(reason);

        var response = await Retry(failed.Id, null);

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var job = await Json(response);
        var branch = reason == JobReason.Initial ? PipelineService.FeatureBranch(1, job.GetProperty("id").GetGuid()) : Branch;
        Assert.Equal(("develop", name, "eski not", branch), Shape(job));
    }

    [Fact]
    public async Task Note_does_not_invent_a_branch_that_is_missing_in_the_repository()
    {
        var failed = await StoppedDevelop(JobReason.Initial);
        ((FakeGitClient)_factory.Git!).FailWhen = method => method == nameof(IGitClient.MergeBaseAsync);

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = "yok sayılır" });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var job = await Json(response);
        Assert.Equal(("develop", "initial", "eski not", PipelineService.FeatureBranch(1, job.GetProperty("id").GetGuid())), Shape(job));
    }

    [Theory]
    [InlineData(JobStatus.Cancelled, 1)]
    [InlineData(JobStatus.Failed, null)]
    public async Task Note_is_ignored_on_a_stopped_or_itemless_develop(JobStatus status, int? seq)
    {
        var failed = await StoppedDevelop(JobReason.VerifyFix, status, seq);

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = "yok sayılır" });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        Assert.Equal(("develop", "verifyFix", "eski not", Branch), Shape(await Json(response)));
    }

    [Fact]
    public async Task Develop_note_over_2000_characters_is_400_and_creates_no_job()
    {
        var failed = await StoppedDevelop(JobReason.Initial);

        var response = await _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = new string('a', 2001) });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Equal("Not en çok 2000 karakter olabilir.", await Error(response));
        Assert.Equal(2, await JobCount());
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Missing_project_folder_or_repository_is_409_and_creates_no_job(bool folderWithoutGit)
    {
        var failed = await FailedVerify(repo: false);
        if (folderWithoutGit)
        {
            Directory.CreateDirectory(ProjectDir);
        }

        var response = await Retry(failed.Id, null);

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Proje klasörü bulunamadı ya da git deposu değil; bilgisayardan bakılmalı.", await Error(response));
        Assert.Equal(5, await JobCount());
    }

    [Fact]
    public async Task Missing_repository_does_not_change_the_answer_for_a_job_that_cannot_be_retried()
    {
        var failed = await FailedVerify(repo: false);
        var develop = (await _store.ListAsync(ProjectId, Ct)).First(j => j.Stage == Stage.Develop);

        var response = await Retry(develop.Id, null);

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
        Assert.Equal("Bu iş yeniden denenemez.", await Error(response));
        Assert.Equal(Stage.Verify, (await _store.ListAsync(ProjectId, Ct))[0].Stage);
        Assert.Equal(failed.Id, (await _store.ListAsync(ProjectId, Ct))[0].Id);
    }

    [Fact]
    public async Task Concurrent_retries_create_one_user_fix()
    {
        var failed = await FailedVerify();

        var responses = await Task.WhenAll(Enumerable.Range(0, 6).Select(i =>
            _client.PostAsJsonAsync($"/api/jobs/{failed.Id}/retry", new { note = $"not {i}" })));

        Assert.Single(responses, r => r.StatusCode == HttpStatusCode.Created);
        Assert.All(responses.Where(r => r.StatusCode != HttpStatusCode.Created), r => Assert.Equal(HttpStatusCode.Conflict, r.StatusCode));
        var jobs = await _store.ListAsync(ProjectId, Ct);
        Assert.Equal(6, jobs.Count);
        Assert.Equal((Stage.Develop, JobReason.UserFix), (jobs[0].Stage, jobs[0].Reason));
    }
}
