using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class JobTransitionsTests
{
    private static readonly HashSet<(JobStatus, JobStatus)> Allowed =
    [
        (JobStatus.Queued, JobStatus.Running),
        (JobStatus.Queued, JobStatus.Cancelled),
        (JobStatus.Running, JobStatus.WaitingGate),
        (JobStatus.Running, JobStatus.Done),
        (JobStatus.Running, JobStatus.Failed),
        (JobStatus.Running, JobStatus.Cancelled),
        (JobStatus.WaitingGate, JobStatus.Approved),
        (JobStatus.WaitingGate, JobStatus.Rejected),
        (JobStatus.WaitingGate, JobStatus.Revised),
    ];

    public static IEnumerable<object[]> AllPairs() =>
        from f in Enum.GetValues<JobStatus>()
        from t in Enum.GetValues<JobStatus>()
        select new object[] { f, t };

    [Fact]
    public void Covers_all_81_pairs_with_9_allowed()
    {
        Assert.Equal(81, AllPairs().Count());
        Assert.Equal(9, AllPairs().Count(p => JobTransitions.CanMove((JobStatus)p[0], (JobStatus)p[1])));
    }

    [Theory]
    [MemberData(nameof(AllPairs))]
    public void Only_listed_transitions_are_allowed(JobStatus from, JobStatus to)
    {
        Assert.Equal(Allowed.Contains((from, to)), JobTransitions.CanMove(from, to));
    }
}
