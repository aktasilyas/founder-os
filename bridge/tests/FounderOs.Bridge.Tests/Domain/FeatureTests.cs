using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Tests.Domain;

public class FeatureTests
{
    private static readonly DateTimeOffset Now = new(2026, 11, 26, 12, 0, 0, TimeSpan.Zero);

    private static Feature F(int seq, FeatureKind kind = FeatureKind.Feature, DateTimeOffset? dropped = null, string title = "Not silme") =>
        new("p", seq, kind, title, "özet", null, Now, dropped);

    private static Job J(Stage stage, JobStatus status, int? featureSeq, string project = "p") =>
        new(Guid.NewGuid(), project, stage, "x", status, null, null, null, null, Now, Now, FeatureSeq: featureSeq);

    [Fact]
    public void State_is_pending_without_jobs()
    {
        Assert.Equal(FeatureState.Pending, Features.StateOf(F(1), []));
        Assert.Equal(FeatureState.Pending, Features.StateOf(F(1), [J(Stage.Develop, JobStatus.Done, 2), J(Stage.Research, JobStatus.Done, null)]));
    }

    [Fact]
    public void State_is_active_when_a_job_carries_the_seq()
    {
        Assert.Equal(FeatureState.Active, Features.StateOf(F(1), [J(Stage.Spec, JobStatus.Queued, 1)]));
        Assert.Equal(FeatureState.Active, Features.StateOf(F(1), [J(Stage.Merge, JobStatus.Running, 1)]));
        Assert.Equal(FeatureState.Active, Features.StateOf(F(1), [J(Stage.Merge, JobStatus.Failed, 1)]));
    }

    [Fact]
    public void State_is_merged_when_the_merge_job_is_done()
    {
        var jobs = new[] { J(Stage.Spec, JobStatus.Done, 1), J(Stage.Merge, JobStatus.Done, 1) };

        Assert.Equal(FeatureState.Merged, Features.StateOf(F(1), jobs));
    }

    [Fact]
    public void State_is_dropped_when_dropped_at_is_set_even_with_jobs()
    {
        Assert.Equal(FeatureState.Dropped, Features.StateOf(F(1, dropped: Now), []));
        Assert.Equal(FeatureState.Dropped, Features.StateOf(F(1, dropped: Now), [J(Stage.Merge, JobStatus.Done, 1)]));
    }

    [Fact]
    public void State_ignores_other_projects_jobs()
    {
        Assert.Equal(FeatureState.Pending, Features.StateOf(F(1), [J(Stage.Merge, JobStatus.Done, 1, project: "baska")]));
    }

    [Fact]
    public void NextPending_puts_fixes_before_features_and_each_group_by_seq()
    {
        var features = new[] { F(2), F(5, FeatureKind.Fix), F(1, FeatureKind.Request), F(6, FeatureKind.Fix) };
        var jobs = new[] { J(Stage.Merge, JobStatus.Done, 1) };

        Assert.Equal(5, Features.NextPending(features, jobs)!.Seq);
        Assert.Equal(2, Features.NextPending([F(2), F(3)], [])!.Seq);
        Assert.Equal(1, Features.NextPending([F(3, FeatureKind.Request), F(1, FeatureKind.Request)], [])!.Seq);
    }

    [Fact]
    public void NextPending_skips_dropped_active_and_merged()
    {
        var features = new[] { F(1, FeatureKind.Fix, dropped: Now), F(2, FeatureKind.Fix), F(3), F(4), F(5) };
        var jobs = new[] { J(Stage.Merge, JobStatus.Done, 2), J(Stage.Develop, JobStatus.Queued, 3) };

        Assert.Equal(4, Features.NextPending(features, jobs)!.Seq);
    }

    [Fact]
    public void NextPending_is_null_when_nothing_waits()
    {
        Assert.Null(Features.NextPending([], []));
        Assert.Null(Features.NextPending([F(1, dropped: Now), F(2)], [J(Stage.Merge, JobStatus.Done, 2)]));
    }

    [Fact]
    public void Folder_uses_two_digit_seq_and_slug()
    {
        Assert.Equal("cikti/ozellikler/03-not-silme", Features.Folder(F(3)));
        Assert.Equal("cikti/ozellikler/12-ilk-ekran", Features.Folder(F(12, title: "İlk Ekran")));
    }
}
