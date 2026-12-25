using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;
using FounderOs.Bridge.Tests.Support;

namespace FounderOs.Bridge.Tests.Application;

public sealed class PipelineServiceTests : IDisposable
{
    private static readonly CancellationToken Ct = CancellationToken.None;
    private readonly TempDb _db = new();
    private readonly IJobStore _store;
    private readonly JobQueue _queue = new();
    private readonly PipelineService _pipeline;

    public PipelineServiceTests()
    {
        _store = _db.CreateStore();
        _pipeline = new PipelineService(_store, _queue, new BridgeOptions());
    }

    public void Dispose() => _db.Dispose();

    private async Task<Job> Finish(Job job, JobStatus status, string? note = null, QualityVerdict? quality = null)
    {
        await _store.TryMoveAsync(job.Id, JobStatus.Queued, JobStatus.Running, new JobPatch(), "kopru", EventType.Status, "x", Ct);
        if (status is JobStatus.Approved or JobStatus.Rejected or JobStatus.Revised)
        {
            await _store.TryMoveAsync(job.Id, JobStatus.Running, JobStatus.WaitingGate, new JobPatch(), "kopru", EventType.Gate, "g", Ct);
            await _store.TryMoveAsync(job.Id, JobStatus.WaitingGate, status, new JobPatch(DecisionNote: note), "kullanici", EventType.Status, "k", Ct);
        }
        else if (status != JobStatus.Running)
        {
            await _store.TryMoveAsync(job.Id, JobStatus.Running, status, new JobPatch(Quality: quality), "kopru", EventType.Status, "y", Ct);
        }
        return (await _store.GetAsync(job.Id, Ct))!;
    }

    private async Task<Job> NewProject(string id = "fatura-takip", string idea = "Serbest çalışanlar için fatura takibi")
    {
        var created = await _store.CreateProjectAsync(id, "Fatura Takip", idea, Ct);
        return created!.Value.FirstJob;
    }

    private async Task<Guid> Dequeue()
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(2));
        return await _queue.DequeueAsync(cts.Token);
    }

    [Fact]
    public async Task Research_done_creates_scope_with_project_idea_and_enqueues_it()
    {
        var research = await Finish(await NewProject(), JobStatus.Done);

        var next = await _pipeline.AdvanceAsync("fatura-takip", Ct);

        Assert.NotNull(next);
        Assert.Equal(Stage.Scope, next.Stage);
        Assert.Equal(JobStatus.Queued, next.Status);
        Assert.Equal("Serbest çalışanlar için fatura takibi", next.Input);
        Assert.Equal(next.Id, await Dequeue());
        Assert.Equal([next.Id, research.Id], (await _store.ListAsync("fatura-takip", Ct)).Select(j => j.Id));
    }

    [Fact]
    public async Task Advance_three_times_creates_one_job()
    {
        await Finish(await NewProject(), JobStatus.Done);

        var results = new[]
        {
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
            await _pipeline.AdvanceAsync("fatura-takip", Ct),
        };

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    [Fact]
    public async Task Parallel_advances_create_one_job()
    {
        await Finish(await NewProject(), JobStatus.Done);

        var results = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => Task.Run(() => _pipeline.AdvanceAsync("fatura-takip", Ct))));

        Assert.Single(results, r => r is not null);
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    // Sözleşme değişti: kapsam onayı artık kuruluşa (plan) gider.
    [Theory]
    [InlineData(Stage.Scope, JobStatus.Approved, Stage.Plan)]
    [InlineData(Stage.Develop, JobStatus.Done, Stage.Verify)]
    [InlineData(Stage.Verify, JobStatus.Done, Stage.Review)]
    [InlineData(Stage.Review, JobStatus.Approved, Stage.Merge)]
    public async Task Chain_follows_pipeline(Stage stage, JobStatus status, Stage expected)
    {
        var first = await Finish(await NewProject(), JobStatus.Done);
        var job = (await _store.CreateNextAsync(first.Id, new NextJob(stage, "fikir"), Ct))!;
        await Finish(job, status);

        var next = await _pipeline.AdvanceAsync("fatura-takip", Ct);

        Assert.Equal(expected, next?.Stage);
    }

    [Theory]
    [InlineData(Stage.Scope, JobStatus.Rejected)]
    [InlineData(Stage.Scope, JobStatus.Running)]
    [InlineData(Stage.Develop, JobStatus.Failed)]
    [InlineData(Stage.Develop, JobStatus.Cancelled)]
    [InlineData(Stage.Merge, JobStatus.Done)]
    public async Task Stops_where_pipeline_has_no_next(Stage stage, JobStatus status)
    {
        var first = await Finish(await NewProject(), JobStatus.Done);
        var job = (await _store.CreateNextAsync(first.Id, new NextJob(stage, "fikir"), Ct))!;
        await Finish(job, status);

        Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));
        Assert.Equal(2, (await _store.ListAsync("fatura-takip", Ct)).Count);
    }

    [Fact]
    public async Task Unknown_or_empty_project_returns_null()
    {
        Assert.Null(await _pipeline.AdvanceAsync("yok", Ct));
        await NewProject();
        Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));
    }

    /// <summary>Kuruluş onaylı, iki maddelik yol haritası; son iş onaylı plan.</summary>
    private async Task<Job> ApprovedPlan()
    {
        var research = await Finish(await NewProject(), JobStatus.Done);
        var plan = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Plan, "fikir"), Ct))!;
        await _store.ReplaceRoadmapAsync("fatura-takip", [("Fatura ekleme", "Fatura eklenir."), ("Fatura silme", "Fatura silinir.")], Ct);
        return await Finish(plan, JobStatus.Approved);
    }

    [Fact]
    public async Task Plan_approval_opens_spec_of_first_item_without_branch()
    {
        await ApprovedPlan();

        var spec = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;

        Assert.Equal(Stage.Spec, spec.Stage);
        Assert.Equal(1, spec.FeatureSeq);
        Assert.Equal(JobReason.Initial, spec.Reason);
        Assert.Null(spec.Branch);
        Assert.Null(spec.Model);
        Assert.Equal("Serbest çalışanlar için fatura takibi", spec.Input);
    }

    [Fact]
    public async Task First_develop_gets_numbered_branch_of_its_own_id_and_later_jobs_reuse_it()
    {
        await ApprovedPlan();
        var spec = await Finish((await _pipeline.AdvanceAsync("fatura-takip", Ct))!, JobStatus.Done);

        var develop = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;
        Assert.Equal(Stage.Develop, develop.Stage);
        Assert.Equal(1, develop.FeatureSeq);
        Assert.Equal("ozellik/01-" + develop.Id.ToString("N")[..8], develop.Branch);
        Assert.Equal(spec.FeatureSeq, develop.FeatureSeq);

        await Finish(develop, JobStatus.Done);
        var verify = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;
        Assert.Equal(Stage.Verify, verify.Stage);
        Assert.Equal(develop.Branch, verify.Branch);

        await Finish(verify, JobStatus.Failed, quality: new QualityVerdict(false, ["kırmızı"], true));
        var fix = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;
        Assert.Equal(Stage.Develop, fix.Stage);
        Assert.Equal(JobReason.VerifyFix, fix.Reason);
        Assert.Equal(develop.Branch, fix.Branch);
        Assert.Null(fix.Model);
    }

    [Fact]
    public async Task Second_review_fix_gets_escalation_model()
    {
        await ApprovedPlan();
        var failed = new QualityVerdict(false, ["kritik"], true);
        var develop = await Finish((await _store.CreateNextAsync((await _store.ListAsync("fatura-takip", Ct))[0].Id,
            new NextJob(Stage.Develop, "fikir", 1, Branch: "ozellik/01-abcdef12"), Ct))!, JobStatus.Done);
        var review = await Finish((await _store.CreateNextAsync(develop.Id, new NextJob(Stage.Review, "fikir", 1, Branch: develop.Branch), Ct))!,
            JobStatus.Done, quality: failed);
        var fix = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;
        Assert.Equal(JobReason.ReviewFix, fix.Reason);
        Assert.Null(fix.Model);
        Assert.Equal("ozellik/01-abcdef12", fix.Branch);

        await Finish(fix, JobStatus.Done);
        await Finish((await _store.CreateNextAsync(fix.Id, new NextJob(Stage.Review, "fikir", 1, Branch: fix.Branch), Ct))!,
            JobStatus.Done, quality: failed);
        var second = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;

        Assert.Equal(JobReason.ReviewFix, second.Reason);
        Assert.Equal("opus", second.Model);
        Assert.Equal("ozellik/01-abcdef12", second.Branch);
    }

    [Fact]
    public async Task Revised_plan_repeats_plan_with_note()
    {
        var research = await Finish(await NewProject(), JobStatus.Done);
        var plan = (await _store.CreateNextAsync(research.Id, new NextJob(Stage.Plan, "fikir"), Ct))!;
        await Finish(plan, JobStatus.Revised, "en çok 4 özellik");

        var again = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;

        Assert.Equal(Stage.Plan, again.Stage);
        Assert.Equal(JobReason.Revise, again.Reason);
        Assert.Equal("en çok 4 özellik", again.Note);
        Assert.Null(again.FeatureSeq);
    }

    private static readonly DateTimeOffset T0 = new(2026, 11, 26, 9, 0, 0, TimeSpan.Zero);

    private static Job Failed(Stage stage, int? seq, JobReason reason, string? branch, string? note = null, string? model = null) =>
        new(Guid.NewGuid(), "p", stage, "fikir", JobStatus.Failed, null, null, "hata", null, T0, T0, seq, reason, note, branch, model);

    [Theory]
    [InlineData(Stage.Spec, JobReason.Initial)]
    [InlineData(Stage.Develop, JobReason.VerifyFix)]
    [InlineData(Stage.Develop, JobReason.ReviewFix)]
    [InlineData(Stage.Develop, JobReason.UserFix)]
    [InlineData(Stage.Verify, JobReason.Initial)]
    [InlineData(Stage.Review, JobReason.Initial)]
    [InlineData(Stage.Merge, JobReason.Initial)]
    public void Retry_keeps_feature_reason_note_model_and_branch(Stage stage, JobReason reason)
    {
        var failed = Failed(stage, 3, reason, stage == Stage.Spec ? null : "ozellik/03-aaaaaaaa", "not", "opus");

        var next = PipelineService.RetryOf(failed);

        Assert.Equal((stage, "fikir", (int?)3, reason, "not", failed.Branch, "opus"),
            (next.Stage, next.Input, next.FeatureSeq, next.Reason, next.Note, next.Branch, next.Model));
        Assert.NotNull(next.Id);
        Assert.NotEqual(failed.Id, next.Id);
    }

    [Fact]
    public void Retry_of_a_first_develop_opens_a_new_branch_named_after_the_new_job()
    {
        var failed = Failed(Stage.Develop, 3, JobReason.Initial, "ozellik/03-aaaaaaaa");

        var next = PipelineService.RetryOf(failed);

        Assert.Equal(PipelineService.FeatureBranch(3, next.Id!.Value), next.Branch);
        Assert.NotEqual(failed.Branch, next.Branch);
    }

    [Fact]
    public void Retry_of_an_old_develop_without_feature_leaves_the_branch_to_the_job_id()
    {
        var next = PipelineService.RetryOf(Failed(Stage.Develop, null, JobReason.Initial, "ozellik/aaaaaaa3"));

        Assert.Null(next.Branch);
        Assert.Null(next.FeatureSeq);
    }

    private static Job FailedVerify(int? seq = 3, bool? fixable = true, JobStatus status = JobStatus.Failed, string? branch = "ozellik/03-aaaaaaaa") =>
        Failed(Stage.Verify, seq, JobReason.Initial, branch, "eski not") with
        {
            Status = status,
            Quality = fixable is { } f ? new QualityVerdict(false, ["test düştü"], f) : null,
        };

    [Fact]
    public void Retry_of_a_fixable_failed_verify_opens_a_user_fix_on_the_item_branch_with_the_note()
    {
        var failed = FailedVerify();

        var next = PipelineService.RetryOf(failed, "  boş listeyi de kontrol et  ");

        Assert.Equal((Stage.Develop, (int?)3, JobReason.UserFix, "boş listeyi de kontrol et", "ozellik/03-aaaaaaaa", (string?)null, "fikir"),
            (next.Stage, next.FeatureSeq, next.Reason, next.Note, next.Branch, next.Model, next.Input));
        Assert.NotNull(next.Id);
        Assert.NotEqual(failed.Id, next.Id);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("")]
    [InlineData("   ")]
    public void Retry_of_a_fixable_failed_verify_without_note_uses_the_default_note(string? note)
    {
        var next = PipelineService.RetryOf(FailedVerify(), note);

        Assert.Equal((Stage.Develop, JobReason.UserFix, PipelineService.DefaultVerifyRecoveryNote), (next.Stage, next.Reason, next.Note));
        Assert.Equal("Doğrulama iki kez düştü; doğrulama raporundaki hataları düzelt.", next.Note);
    }

    [Fact]
    public void Retry_of_a_fixable_failed_verify_without_branch_does_not_invent_one()
    {
        var next = PipelineService.RetryOf(FailedVerify(branch: null));

        Assert.Equal((Stage.Develop, JobReason.UserFix), (next.Stage, next.Reason));
        Assert.Null(next.Branch);
    }

    [Theory]
    [InlineData("duzeltilemez")]
    [InlineData("kalite-yok")]
    [InlineData("maddesiz")]
    [InlineData("iptal")]
    public void Other_verify_retries_repeat_verify_and_ignore_the_note(string why)
    {
        var failed = why switch
        {
            "duzeltilemez" => FailedVerify(fixable: false),
            "kalite-yok" => FailedVerify(fixable: null),
            "maddesiz" => FailedVerify(seq: null),
            _ => FailedVerify(status: JobStatus.Cancelled),
        };

        var next = PipelineService.RetryOf(failed, "yok sayılır");

        Assert.False(PipelineService.RecoversToDevelop(failed), why);
        Assert.Equal((Stage.Verify, failed.FeatureSeq, JobReason.Initial, "eski not", failed.Branch),
            (next.Stage, next.FeatureSeq, next.Reason, next.Note, next.Branch));
    }

    [Theory]
    [InlineData(JobReason.Initial)]
    [InlineData(JobReason.VerifyFix)]
    [InlineData(JobReason.ReviewFix)]
    [InlineData(JobReason.UserFix)]
    public void Develop_retry_with_a_note_opens_a_user_fix_on_the_failed_branch(JobReason reason)
    {
        var failed = Failed(Stage.Develop, 3, reason, "ozellik/03-aaaaaaaa", "eski not", "opus") with
        {
            Quality = new QualityVerdict(false, ["x"], true),
        };

        var next = PipelineService.RetryOf(failed, "  yeni not  ");

        Assert.True(PipelineService.AcceptsDeveloperNote(failed));
        Assert.Equal((Stage.Develop, (int?)3, JobReason.UserFix, "yeni not", "ozellik/03-aaaaaaaa", (string?)null, "fikir"),
            (next.Stage, next.FeatureSeq, next.Reason, next.Note, next.Branch, next.Model, next.Input));
        Assert.NotNull(next.Id);
        Assert.NotEqual(failed.Id, next.Id);
    }

    [Theory]
    [InlineData(JobReason.Initial, null)]
    [InlineData(JobReason.Initial, "   ")]
    [InlineData(JobReason.VerifyFix, null)]
    [InlineData(JobReason.VerifyFix, "   ")]
    [InlineData(JobReason.ReviewFix, null)]
    [InlineData(JobReason.ReviewFix, "   ")]
    public void Develop_retry_without_a_note_keeps_reason_note_and_branch_rule(JobReason reason, string? note)
    {
        var failed = Failed(Stage.Develop, 3, reason, "ozellik/03-aaaaaaaa", "eski not", "opus");

        var next = PipelineService.RetryOf(failed, note);

        var branch = reason == JobReason.Initial ? PipelineService.FeatureBranch(3, next.Id!.Value) : "ozellik/03-aaaaaaaa";
        Assert.Equal((Stage.Develop, reason, "eski not", branch, "opus"), (next.Stage, next.Reason, next.Note, next.Branch, next.Model));
    }

    [Theory]
    [InlineData("iptal")]
    [InlineData("maddesiz")]
    [InlineData("dalsiz")]
    [InlineData("gorev-tanimi")]
    [InlineData("inceleme")]
    [InlineData("birlestirme")]
    public void Note_is_ignored_on_jobs_that_cannot_take_it(string why)
    {
        const string branch = "ozellik/03-aaaaaaaa";
        var failed = why switch
        {
            "iptal" => Failed(Stage.Develop, 3, JobReason.VerifyFix, branch, "eski not") with { Status = JobStatus.Cancelled },
            "maddesiz" => Failed(Stage.Develop, null, JobReason.VerifyFix, branch, "eski not"),
            "dalsiz" => Failed(Stage.Develop, 3, JobReason.VerifyFix, null, "eski not"),
            "gorev-tanimi" => Failed(Stage.Spec, 3, JobReason.Initial, null, "eski not"),
            "inceleme" => Failed(Stage.Review, 3, JobReason.Initial, branch, "eski not"),
            _ => Failed(Stage.Merge, 3, JobReason.Initial, branch, "eski not"),
        };

        var next = PipelineService.RetryOf(failed, "yok sayılır");

        Assert.False(PipelineService.AcceptsDeveloperNote(failed), why);
        Assert.Equal((failed.Stage, failed.FeatureSeq, failed.Reason, "eski not", failed.Branch),
            (next.Stage, next.FeatureSeq, next.Reason, next.Note, next.Branch));
    }

    [Fact]
    public async Task User_fix_after_a_second_verify_failure_reopens_the_verify_fix_budget()
    {
        // Verify düşer → VerifyFix → Verify yine düşer (zincir durur) → retry: UserFix → Verify düşer → yeniden VerifyFix.
        var created = (await _store.CreateProjectAsync("fatura-takip", "Fatura Takip", "fikir", Ct))!.Value.FirstJob;
        var job = await Finish(created, JobStatus.Done);
        var fixable = new QualityVerdict(false, ["test düştü"], true);
        job = await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Develop, "fikir", 1, Branch: "ozellik/01-abcdef12"), Ct))!, JobStatus.Done);
        job = await Finish((await _store.CreateNextAsync(job.Id, new NextJob(Stage.Verify, "fikir", 1, Branch: "ozellik/01-abcdef12"), Ct))!, JobStatus.Failed, quality: fixable);
        job = await Finish((await _pipeline.AdvanceAsync("fatura-takip", Ct))!, JobStatus.Done);
        Assert.Equal(JobReason.VerifyFix, job.Reason);
        job = await Finish((await _pipeline.AdvanceAsync("fatura-takip", Ct))!, JobStatus.Failed, quality: fixable);
        Assert.Equal(Stage.Verify, job.Stage);
        Assert.Null(await _pipeline.AdvanceAsync("fatura-takip", Ct));

        var userFix = (await _store.CreateNextAsync(job.Id, PipelineService.RetryOf(job, "tarih biçimini düzelt"), Ct))!;
        Assert.Equal((Stage.Develop, JobReason.UserFix, "tarih biçimini düzelt", "ozellik/01-abcdef12"),
            (userFix.Stage, userFix.Reason, userFix.Note, userFix.Branch));
        job = await Finish(userFix, JobStatus.Done);
        job = await Finish((await _pipeline.AdvanceAsync("fatura-takip", Ct))!, JobStatus.Failed, quality: fixable);
        Assert.Equal(Stage.Verify, job.Stage);

        var again = (await _pipeline.AdvanceAsync("fatura-takip", Ct))!;
        Assert.Equal((Stage.Develop, JobReason.VerifyFix, "ozellik/01-abcdef12"), (again.Stage, again.Reason, again.Branch));
    }

    [Fact]
    public void Retry_of_a_revised_scope_keeps_the_note()
    {
        var next = PipelineService.RetryOf(Failed(Stage.Scope, null, JobReason.Revise, null, "daha dar"));

        Assert.Equal((Stage.Scope, JobReason.Revise, "daha dar"), (next.Stage, next.Reason, next.Note));
    }
}
