using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Api;

/// <summary>Son 24 saatin özeti (F1-2), salt okuma. Sözleşme: <c>docs/superpowers/plans/2026-11-30-f1-2-gunluk-ozet-kopru.md</c>.</summary>
public static class DigestEndpoints
{
    public static void MapDigestEndpoints(this IEndpointRouteBuilder app) => app.MapGet("/api/digest", GetAsync);

    private static async Task<IResult> GetAsync(IJobStore jobs, IGoalStore goals, IClock clock, CancellationToken ct)
    {
        var now = clock.UtcNow;
        var (since, until) = DigestBuilder.WindowEndingAt(now);
        var activeGoals = await goals.ListActiveAsync(ct);
        int GoalCount(GoalHorizon h) => activeGoals.Count(g => g.Horizon == h);
        var counts = new DigestCounts(
            Done: await jobs.CountMovedToAsync(JobStatus.Done, since, until, ct),
            WaitingGate: (await jobs.ListByStatusAsync(JobStatus.WaitingGate, ct)).Count,
            Failed: await jobs.CountMovedToAsync(JobStatus.Failed, since, until, ct),
            ActiveProjects: await ActiveProjectCountAsync(jobs, ct),
            GoalsDay: GoalCount(GoalHorizon.Day),
            GoalsWeek: GoalCount(GoalHorizon.Week),
            GoalsMonth: GoalCount(GoalHorizon.Month),
            GoalsQuarter: GoalCount(GoalHorizon.Quarter));
        return Results.Ok(DigestView.Of(DigestBuilder.Build(counts, now)));
    }

    /// <summary>Etkin proje tanımı proje sınırınınkiyle aynıdır: arşivsiz, işi olan ve evresi <see cref="ProjectLimits.IsActive"/>.</summary>
    private static async Task<int> ActiveProjectCountAsync(IJobStore store, CancellationToken ct)
    {
        var count = 0;
        foreach (var project in await store.ListProjectsAsync(ct))
        {
            var jobs = await store.ListAsync(project.Id, ct);
            if (jobs.Count > 0 && ProjectLimits.IsActive(ProjectPhases.Of(jobs, await store.ListFeaturesAsync(project.Id, ct))))
            {
                count++;
            }
        }
        return count;
    }
}
