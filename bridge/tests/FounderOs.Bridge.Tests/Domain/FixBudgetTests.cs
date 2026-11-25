using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public sealed class FixBudgetTests
{
    private static readonly DateTimeOffset T0 = new(2026, 11, 26, 9, 0, 0, TimeSpan.Zero);
    private static int _n;

    private static Job J(Stage stage, JobStatus status = JobStatus.Done, JobReason reason = JobReason.Initial, bool? passed = null) =>
        new(Guid.NewGuid(), "p", stage, "", status, null, null, null, null, T0.AddMinutes(_n++), T0.AddMinutes(_n),
            FeatureSeq: 1, Reason: reason,
            Quality: passed is null ? null : new QualityVerdict(passed.Value, [], !passed.Value));

    // Verilen sırada eskiden yeniye yazılır, döndürürken yeni → eski çevrilir.
    private static IReadOnlyList<Job> Newest(params Job[] oldestFirst) => oldestFirst.Reverse().ToList();

    private static readonly QualityVerdict Pass = new(true, [], false);
    private static readonly QualityVerdict Fixable = new(false, ["x"], true);
    private static readonly QualityVerdict Hard = new(false, ["x"], false);

    [Theory]
    [InlineData(0, ReviewOutcome.Fix)]
    [InlineData(1, ReviewOutcome.Fix)]
    [InlineData(2, ReviewOutcome.Gate)]
    [InlineData(5, ReviewOutcome.Gate)]
    public void Decide_allows_two_review_fix_rounds(int failedBefore, ReviewOutcome expected)
    {
        Assert.Equal(expected, FixBudget.Decide(Fixable, failedBefore));
    }

    [Fact]
    public void Decide_merges_when_passed_and_gates_when_not_fixable()
    {
        Assert.Equal(ReviewOutcome.AutoMerge, FixBudget.Decide(Pass, 0));
        Assert.Equal(ReviewOutcome.AutoMerge, FixBudget.Decide(Pass, 9));
        Assert.Equal(ReviewOutcome.Gate, FixBudget.Decide(Hard, 0));
    }

    [Fact]
    public void Escalate_from_the_second_round()
    {
        Assert.False(FixBudget.Escalate(0));
        Assert.True(FixBudget.Escalate(1));
        Assert.True(FixBudget.Escalate(2));
    }

    [Fact]
    public void FailedReviews_counts_failed_done_reviews_since_the_initial_develop()
    {
        var jobs = Newest(
            J(Stage.Develop), J(Stage.Verify), J(Stage.Review, passed: false),
            J(Stage.Develop, reason: JobReason.ReviewFix), J(Stage.Verify), J(Stage.Review, passed: false));

        Assert.Equal(2, FixBudget.FailedReviews(jobs));
    }

    [Fact]
    public void FailedReviews_resets_after_a_user_fix()
    {
        var jobs = Newest(
            J(Stage.Develop), J(Stage.Review, passed: false),
            J(Stage.Develop, reason: JobReason.ReviewFix), J(Stage.Review, passed: false),
            J(Stage.Develop, reason: JobReason.UserFix));

        Assert.Equal(0, FixBudget.FailedReviews(jobs));

        var later = Newest(
            J(Stage.Develop), J(Stage.Review, passed: false),
            J(Stage.Develop, reason: JobReason.UserFix), J(Stage.Review, passed: false));

        Assert.Equal(1, FixBudget.FailedReviews(later));
    }

    [Fact]
    public void FailedReviews_ignores_failed_status_passed_and_unevaluated_reviews()
    {
        var jobs = Newest(
            J(Stage.Develop),
            J(Stage.Review, status: JobStatus.Failed, passed: false),
            J(Stage.Review, passed: true),
            J(Stage.Review));

        Assert.Equal(0, FixBudget.FailedReviews(jobs));
    }

    [Fact]
    public void FailedReviews_is_zero_without_jobs()
    {
        Assert.Equal(0, FixBudget.FailedReviews([]));
    }

    [Fact]
    public void CanVerifyFix_only_when_the_latest_develop_is_not_a_verify_fix()
    {
        Assert.True(FixBudget.CanVerifyFix(Newest(J(Stage.Develop), J(Stage.Verify))));
        Assert.False(FixBudget.CanVerifyFix(Newest(J(Stage.Develop), J(Stage.Verify), J(Stage.Develop, reason: JobReason.VerifyFix), J(Stage.Verify))));
        Assert.True(FixBudget.CanVerifyFix(Newest(J(Stage.Develop, reason: JobReason.ReviewFix), J(Stage.Verify))));
        Assert.True(FixBudget.CanVerifyFix([]));
    }

    [Fact]
    public void CanVerifyFix_stays_false_when_retry_opens_a_second_verify_fix()
    {
        var jobs = Newest(
            J(Stage.Develop), J(Stage.Verify),
            J(Stage.Develop, status: JobStatus.Failed, reason: JobReason.VerifyFix),
            J(Stage.Develop, reason: JobReason.VerifyFix), J(Stage.Verify));

        Assert.False(FixBudget.CanVerifyFix(jobs));
    }
}
