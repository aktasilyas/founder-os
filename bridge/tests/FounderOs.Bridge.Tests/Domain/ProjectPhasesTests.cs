using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class ProjectPhasesTests
{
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

    private static Job JobAt(Stage stage, JobStatus status)
    {
        var now = new DateTimeOffset(2026, 11, 25, 12, 0, 0, TimeSpan.Zero);
        return new Job(Guid.NewGuid(), "a", stage, "x", status, null, null, null, null, now, now);
    }

    [Theory]
    [MemberData(nameof(AllPairs))]
    public void Phase_follows_latest_job(Stage stage, JobStatus status)
    {
        Assert.Equal(Expected(stage, status), ProjectPhases.Of(JobAt(stage, status)));
    }

    [Theory]
    [InlineData(Stage.Merge, JobStatus.Done, ProjectPhase.Merged)]
    [InlineData(Stage.Research, JobStatus.Done, ProjectPhase.Working)]
    [InlineData(Stage.Scope, JobStatus.WaitingGate, ProjectPhase.AwaitingDecision)]
    [InlineData(Stage.Review, JobStatus.Rejected, ProjectPhase.Stopped)]
    [InlineData(Stage.Develop, JobStatus.Cancelled, ProjectPhase.Failed)]
    [InlineData(Stage.Scope, JobStatus.Approved, ProjectPhase.Working)]
    [InlineData(Stage.Plan, JobStatus.Revised, ProjectPhase.Working)]
    public void Spot_checks(Stage stage, JobStatus status, ProjectPhase phase)
    {
        Assert.Equal(phase, ProjectPhases.Of(JobAt(stage, status)));
    }
}
