using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class PipelineTests
{
    private static readonly Dictionary<(Stage, JobStatus), Stage> Expected = new()
    {
        [(Stage.Research, JobStatus.Done)] = Stage.Scope,
        [(Stage.Scope, JobStatus.Approved)] = Stage.Develop,
        [(Stage.Develop, JobStatus.Done)] = Stage.Verify,
        [(Stage.Verify, JobStatus.Done)] = Stage.Review,
        [(Stage.Review, JobStatus.Approved)] = Stage.Merge,
    };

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

    [Theory]
    [MemberData(nameof(AllPairs))]
    public void Only_five_pairs_lead_to_a_next_stage(Stage stage, JobStatus status)
    {
        Stage? expected = Expected.TryGetValue((stage, status), out var next) ? next : null;

        Assert.Equal(expected, Pipeline.Next(stage, status));
    }

    [Fact]
    public void Stage_and_status_names_are_camel_case()
    {
        Assert.Equal(["research", "scope", "plan", "spec", "develop", "verify", "review", "merge"], Enum.GetValues<Stage>().Select(Names.Of));
        Assert.Equal("revised", Names.Of(JobStatus.Revised));
        Assert.Equal("done", Names.Of(JobStatus.Done));
    }
}
