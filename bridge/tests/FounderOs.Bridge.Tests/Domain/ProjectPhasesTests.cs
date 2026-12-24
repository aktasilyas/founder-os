using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class ProjectPhasesTests
{
    private static readonly DateTimeOffset Now = new(2026, 11, 25, 12, 0, 0, TimeSpan.Zero);
    private static readonly QualityVerdict Fixable = new(false, ["test kırmızı"], true);

    public static IEnumerable<object[]> AllPairs() =>
        from s in Enum.GetValues<Stage>()
        from j in Enum.GetValues<JobStatus>()
        select new object[] { s, j };

    private static ProjectPhase Expected(Stage stage, JobStatus status) => status switch
    {
        JobStatus.Queued or JobStatus.Running or JobStatus.Revised => ProjectPhase.Working,
        JobStatus.WaitingGate => ProjectPhase.AwaitingDecision,
        JobStatus.Rejected => ProjectPhase.Stopped,
        JobStatus.Failed or JobStatus.Cancelled => ProjectPhase.Failed,
        JobStatus.Done when stage == Stage.Merge => ProjectPhase.Merged,
        JobStatus.Done or JobStatus.Approved => ProjectPhase.Working,
        _ => throw new ArgumentOutOfRangeException(nameof(status)),
    };

    private static Job JobAt(Stage stage, JobStatus status, int? seq = null, JobReason reason = JobReason.Initial, QualityVerdict? quality = null) =>
        new(Guid.NewGuid(), "a", stage, "x", status, null, null, null, null, Now, Now, seq, reason, Quality: quality);

    private static Feature F(int seq) => new("a", seq, FeatureKind.Feature, $"İş {seq}", "özet", null, Now, null);

    // Sözleşme değişti: imza (jobs, features). Tek iş ve boş yol haritasıyla K4 tablosu aynen geçerli.
    [Theory]
    [MemberData(nameof(AllPairs))]
    public void Phase_follows_latest_job(Stage stage, JobStatus status)
    {
        Assert.Equal(Expected(stage, status), ProjectPhases.Of([JobAt(stage, status)], []));
    }

    [Theory]
    [InlineData(Stage.Merge, JobStatus.Done, ProjectPhase.Merged)]
    [InlineData(Stage.Research, JobStatus.Done, ProjectPhase.Working)]
    [InlineData(Stage.Scope, JobStatus.WaitingGate, ProjectPhase.AwaitingDecision)]
    [InlineData(Stage.Review, JobStatus.Rejected, ProjectPhase.Stopped)]
    [InlineData(Stage.Develop, JobStatus.Cancelled, ProjectPhase.Failed)]
    [InlineData(Stage.Scope, JobStatus.Approved, ProjectPhase.Working)]
    [InlineData(Stage.Plan, JobStatus.Revised, ProjectPhase.Working)]
    [InlineData(Stage.Review, JobStatus.Revised, ProjectPhase.Working)]
    public void Spot_checks(Stage stage, JobStatus status, ProjectPhase phase)
    {
        Assert.Equal(phase, ProjectPhases.Of([JobAt(stage, status)], []));
    }

    [Fact]
    public void Red_verify_with_fix_left_is_working_and_without_is_failed()
    {
        var red = JobAt(Stage.Verify, JobStatus.Failed, 1, quality: Fixable);

        Assert.Equal(ProjectPhase.Working, ProjectPhases.Of([red, JobAt(Stage.Develop, JobStatus.Done, 1)], [F(1)]));
        Assert.Equal(ProjectPhase.Failed, ProjectPhases.Of([red, JobAt(Stage.Develop, JobStatus.Done, 1, JobReason.VerifyFix)], [F(1)]));
    }

    [Fact]
    public void Merge_with_pending_item_is_working_and_without_is_merged()
    {
        var merge = JobAt(Stage.Merge, JobStatus.Done, 1);

        Assert.Equal(ProjectPhase.Working, ProjectPhases.Of([merge], [F(1), F(2)]));
        Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of([merge], [F(1)]));
    }

    [Theory]
    [InlineData(JobStatus.Failed)]
    [InlineData(JobStatus.Cancelled)]
    public void Skipped_stuck_item_is_working_with_a_pending_item_merged_with_a_merged_one_and_failed_otherwise(JobStatus status)
    {
        var stuck = JobAt(Stage.Verify, status, 2, quality: Fixable);
        var merge = JobAt(Stage.Merge, JobStatus.Done, 1);
        var dropped = F(2) with { DroppedAt = Now };

        Assert.Equal(ProjectPhase.Working, ProjectPhases.Of([stuck, merge], [F(1), dropped, F(3)]));
        Assert.Equal(ProjectPhase.Merged, ProjectPhases.Of([stuck, merge], [F(1), dropped]));
        Assert.Equal(ProjectPhase.Working, ProjectPhases.Of([stuck], [dropped, F(3)]));
        Assert.Equal(ProjectPhase.Failed, ProjectPhases.Of([stuck], [dropped]));
    }

    [Fact]
    public void Stuck_item_still_on_the_roadmap_is_failed_even_after_a_merge()
    {
        Assert.Equal(ProjectPhase.Failed,
            ProjectPhases.Of([JobAt(Stage.Develop, JobStatus.Failed, 2), JobAt(Stage.Merge, JobStatus.Done, 1)], [F(1), F(2), F(3)]));
    }
}
