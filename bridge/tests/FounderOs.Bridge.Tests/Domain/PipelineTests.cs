using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class PipelineTests
{
    private static readonly DateTimeOffset T0 = new(2026, 11, 26, 9, 0, 0, TimeSpan.Zero);
    private static readonly QualityVerdict Fixable = new(false, ["test kırmızı"], true);
    private static readonly QualityVerdict Passed = new(true, [], false);
    private static readonly QualityVerdict FailedReview = new(false, ["kritik bulgu"], true);

    /// <summary>Tabloda bir satırı olan (aşama, durum) çiftleri; diğerleri her zaman null.</summary>
    private static readonly HashSet<(Stage, JobStatus)> Listed =
    [
        (Stage.Research, JobStatus.Done),
        (Stage.Scope, JobStatus.Approved),
        (Stage.Scope, JobStatus.Revised),
        (Stage.Plan, JobStatus.Revised),
        (Stage.Plan, JobStatus.Approved),
        (Stage.Spec, JobStatus.Done),
        (Stage.Develop, JobStatus.Done),
        (Stage.Verify, JobStatus.Done),
        (Stage.Verify, JobStatus.Failed),
        (Stage.Review, JobStatus.Done),
        (Stage.Review, JobStatus.Approved),
        (Stage.Review, JobStatus.Revised),
        (Stage.Merge, JobStatus.Done),
    ];

    private static Job J(Stage stage, JobStatus status, int? seq = null, JobReason reason = JobReason.Initial,
        QualityVerdict? quality = null, string? decisionNote = null) =>
        new(Guid.NewGuid(), "p", stage, "fikir", status, null, null, null, decisionNote, T0, T0, seq, reason, Quality: quality);

    private static Feature F(int seq, FeatureKind kind = FeatureKind.Feature) =>
        new("p", seq, kind, $"İş {seq}", "özet", null, T0, null);

    private static NextStep? Next(IReadOnlyList<Feature> features, params Job[] newestFirst) => Pipeline.Next(newestFirst, features);

    public static IEnumerable<object[]> AllPairs() =>
        from s in Enum.GetValues<Stage>()
        from j in Enum.GetValues<JobStatus>()
        select new object[] { s, j };

    [Fact]
    public void Covers_all_72_pairs()
    {
        Assert.Equal(8, Enum.GetValues<Stage>().Length);
        Assert.Equal(9, Enum.GetValues<JobStatus>().Length);
        Assert.Equal(72, AllPairs().Count());
    }

    // Eski sözleşme (yalnız beş çift) yerine: tabloda olmayan her çift null; madde numaralı tek iş, eşik sonucu yok.
    [Theory]
    [MemberData(nameof(AllPairs))]
    public void Pairs_outside_the_table_lead_nowhere(Stage stage, JobStatus status)
    {
        if (Listed.Contains((stage, status)))
        {
            return;
        }
        Assert.Null(Next([F(1)], J(stage, status, 1)));
        Assert.Null(Next([F(1)], J(stage, status)));
    }

    [Fact]
    public void Research_done_leads_to_scope()
    {
        Assert.Equal(new NextStep(Stage.Scope, null, JobReason.Initial, null, false), Next([], J(Stage.Research, JobStatus.Done)));
    }

    [Fact]
    public void Scope_approved_leads_to_plan()
    {
        Assert.Equal(new NextStep(Stage.Plan, null, JobReason.Initial, null, false),
            Next([], J(Stage.Scope, JobStatus.Approved), J(Stage.Research, JobStatus.Done)));
    }

    [Theory]
    [InlineData(Stage.Scope)]
    [InlineData(Stage.Plan)]
    public void Revised_gate_repeats_the_stage_with_the_note(Stage stage)
    {
        Assert.Equal(new NextStep(stage, null, JobReason.Revise, "daha dar olsun", false),
            Next([], J(stage, JobStatus.Revised, decisionNote: "daha dar olsun")));
    }

    [Fact]
    public void Plan_approved_leads_to_spec_of_first_pending_item()
    {
        Assert.Equal(new NextStep(Stage.Spec, 1, JobReason.Initial, null, false), Next([F(1), F(2)], J(Stage.Plan, JobStatus.Approved)));
    }

    [Fact]
    public void Plan_approved_with_empty_roadmap_leads_nowhere()
    {
        Assert.Null(Next([], J(Stage.Plan, JobStatus.Approved)));
    }

    [Fact]
    public void Spec_done_leads_to_develop_of_the_same_item()
    {
        Assert.Equal(new NextStep(Stage.Develop, 2, JobReason.Initial, null, false), Next([F(1), F(2)], J(Stage.Spec, JobStatus.Done, 2)));
    }

    [Fact]
    public void Develop_done_leads_to_verify_and_verify_done_to_review()
    {
        Assert.Equal(new NextStep(Stage.Verify, 1, JobReason.Initial, null, false), Next([F(1)], J(Stage.Develop, JobStatus.Done, 1)));
        Assert.Equal(new NextStep(Stage.Review, 1, JobReason.Initial, null, false), Next([F(1)], J(Stage.Verify, JobStatus.Done, 1)));
    }

    [Fact]
    public void Red_verify_leads_to_one_verify_fix()
    {
        var develop = J(Stage.Develop, JobStatus.Done, 1);

        Assert.Equal(new NextStep(Stage.Develop, 1, JobReason.VerifyFix, null, false),
            Next([F(1)], J(Stage.Verify, JobStatus.Failed, 1, quality: Fixable), develop));
    }

    [Fact]
    public void Second_red_verify_in_a_row_leads_nowhere()
    {
        Assert.Null(Next([F(1)],
            J(Stage.Verify, JobStatus.Failed, 1, quality: Fixable),
            J(Stage.Develop, JobStatus.Done, 1, JobReason.VerifyFix),
            J(Stage.Verify, JobStatus.Failed, 1, quality: Fixable),
            J(Stage.Develop, JobStatus.Done, 1)));
    }

    [Fact]
    public void Failed_verify_without_quality_or_unfixable_leads_nowhere()
    {
        // Köprü yeniden başladı, iptal, git hatası: Quality yazılmaz.
        Assert.Null(Next([F(1)], J(Stage.Verify, JobStatus.Failed, 1), J(Stage.Develop, JobStatus.Done, 1)));
        Assert.Null(Next([F(1)], J(Stage.Verify, JobStatus.Failed, 1, quality: Fixable with { Fixable = false }), J(Stage.Develop, JobStatus.Done, 1)));
    }

    [Fact]
    public void Review_done_without_quality_leads_nowhere()
    {
        Assert.Null(Next([F(1)], J(Stage.Review, JobStatus.Done, 1)));
    }

    [Fact]
    public void Passed_review_leads_to_merge()
    {
        Assert.Equal(new NextStep(Stage.Merge, 1, JobReason.Initial, null, false), Next([F(1)], J(Stage.Review, JobStatus.Done, 1, quality: Passed)));
    }

    [Fact]
    public void First_failed_review_leads_to_review_fix_without_escalation()
    {
        Assert.Equal(new NextStep(Stage.Develop, 1, JobReason.ReviewFix, null, false),
            Next([F(1)],
                J(Stage.Review, JobStatus.Done, 1, quality: FailedReview),
                J(Stage.Verify, JobStatus.Done, 1),
                J(Stage.Develop, JobStatus.Done, 1)));
    }

    [Fact]
    public void Second_failed_review_escalates()
    {
        Assert.Equal(new NextStep(Stage.Develop, 1, JobReason.ReviewFix, null, true),
            Next([F(1)],
                J(Stage.Review, JobStatus.Done, 1, quality: FailedReview),
                J(Stage.Verify, JobStatus.Done, 1),
                J(Stage.Develop, JobStatus.Done, 1, JobReason.ReviewFix),
                J(Stage.Review, JobStatus.Done, 1, quality: FailedReview),
                J(Stage.Verify, JobStatus.Done, 1),
                J(Stage.Develop, JobStatus.Done, 1)));
    }

    [Fact]
    public void Failed_reviews_of_other_items_do_not_count()
    {
        Assert.Equal(new NextStep(Stage.Develop, 2, JobReason.ReviewFix, null, false),
            Next([F(1), F(2)],
                J(Stage.Review, JobStatus.Done, 2, quality: FailedReview),
                J(Stage.Develop, JobStatus.Done, 2),
                J(Stage.Review, JobStatus.Done, 1, quality: FailedReview),
                J(Stage.Develop, JobStatus.Done, 1)));
    }

    [Fact]
    public void Approved_review_leads_to_merge()
    {
        Assert.Equal(new NextStep(Stage.Merge, 1, JobReason.Initial, null, false), Next([F(1)], J(Stage.Review, JobStatus.Approved, 1)));
    }

    [Fact]
    public void Revised_review_leads_to_user_fix_with_the_note()
    {
        Assert.Equal(new NextStep(Stage.Develop, 1, JobReason.UserFix, "butonu büyüt", false),
            Next([F(1)], J(Stage.Review, JobStatus.Revised, 1, decisionNote: "butonu büyüt")));
    }

    [Fact]
    public void Merge_done_leads_to_spec_of_next_pending_item_or_nowhere()
    {
        var merge = J(Stage.Merge, JobStatus.Done, 1);

        Assert.Equal(new NextStep(Stage.Spec, 2, JobReason.Initial, null, false), Next([F(1), F(2)], merge));
        Assert.Null(Next([F(1)], merge));
    }

    [Fact]
    public void Merge_done_picks_pending_fix_first()
    {
        Assert.Equal(new NextStep(Stage.Spec, 3, JobReason.Initial, null, false),
            Next([F(1), F(2), F(3, FeatureKind.Fix)], J(Stage.Merge, JobStatus.Done, 1)));
    }

    [Fact]
    public void Old_jobs_without_item_keep_the_k4_chain()
    {
        Assert.Equal(new NextStep(Stage.Verify, null, JobReason.Initial, null, false), Next([], J(Stage.Develop, JobStatus.Done)));
        Assert.Equal(new NextStep(Stage.Review, null, JobReason.Initial, null, false), Next([], J(Stage.Verify, JobStatus.Done)));
        Assert.Null(Next([], J(Stage.Verify, JobStatus.Failed, quality: Fixable), J(Stage.Develop, JobStatus.Done)));
        Assert.Equal(new NextStep(Stage.Merge, null, JobReason.Initial, null, false), Next([], J(Stage.Review, JobStatus.Approved)));
        Assert.Null(Next([], J(Stage.Review, JobStatus.Done, quality: Passed)));
        Assert.Null(Next([], J(Stage.Review, JobStatus.Revised, decisionNote: "not")));
        Assert.Null(Next([F(1)], J(Stage.Merge, JobStatus.Done)));
    }

    [Fact]
    public void Empty_history_leads_nowhere()
    {
        Assert.Null(Pipeline.Next([], []));
    }

    [Fact]
    public void Stage_and_status_names_are_camel_case()
    {
        Assert.Equal(["research", "scope", "plan", "spec", "develop", "verify", "review", "merge"], Enum.GetValues<Stage>().Select(Names.Of));
        Assert.Equal("revised", Names.Of(JobStatus.Revised));
        Assert.Equal("done", Names.Of(JobStatus.Done));
    }

    private static Feature Dropped(int seq) => F(seq) with { DroppedAt = T0 };

    public static IEnumerable<object[]> StuckPairs() =>
        from s in new[] { Stage.Spec, Stage.Develop, Stage.Verify, Stage.Review, Stage.Merge }
        from j in new[] { JobStatus.Failed, JobStatus.Cancelled }
        select new object[] { s, j };

    [Theory]
    [MemberData(nameof(StuckPairs))]
    public void Skipped_stuck_item_leads_to_spec_of_the_next_pending_item_or_nowhere(Stage stage, JobStatus status)
    {
        var stuck = J(stage, status, 1);

        Assert.Equal(new NextStep(Stage.Spec, 2, JobReason.Initial, null, false), Next([Dropped(1), F(2), F(3)], stuck));
        Assert.Equal(new NextStep(Stage.Spec, 3, JobReason.Initial, null, false), Next([Dropped(1), F(2), F(3, FeatureKind.Fix)], stuck));
        Assert.Null(Next([Dropped(1)], stuck));
        Assert.Null(Next([Dropped(1), Dropped(2)], stuck));
        // Başka maddenin çıkarılması takılan maddeyi atlatmaz.
        Assert.Null(Next([F(1), Dropped(2), F(3)], stuck));
    }

    [Fact]
    public void Skipped_item_with_a_fixable_red_verify_opens_no_fix()
    {
        var red = J(Stage.Verify, JobStatus.Failed, 1, quality: Fixable);
        var develop = J(Stage.Develop, JobStatus.Done, 1);

        Assert.Equal(new NextStep(Stage.Develop, 1, JobReason.VerifyFix, null, false), Next([F(1), F(2)], red, develop));
        Assert.Equal(new NextStep(Stage.Spec, 2, JobReason.Initial, null, false), Next([Dropped(1), F(2)], red, develop));
        Assert.Null(Next([Dropped(1)], red, develop));
    }
}
