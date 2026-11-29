using FounderOs.Bridge.Application;
using FounderOs.Bridge.Domain;

namespace FounderOs.Bridge.Api;

/// <summary>Kurucunun hedefleri (F1-1). Sözleşme: <c>docs/superpowers/plans/2026-11-30-f1-1-hedef-kaydi-kopru.md</c>.</summary>
public static class GoalEndpoints
{
    public static void MapGoalEndpoints(this IEndpointRouteBuilder app)
    {
        var goals = app.MapGroup("/api/goals");
        goals.MapGet("", ListAsync);
        goals.MapPost("", CreateAsync);
        // Kimlik metin olarak alınır: Guid olmayan kimlik de aynı 404 gövdesini alır.
        goals.MapPost("{id}/archive", ArchiveAsync);
    }

    private static IResult Error(int status, string message) => Results.Json(new ErrorResponse(message), statusCode: status);

    private static async Task<IResult> ListAsync(IGoalStore store, CancellationToken ct) =>
        Results.Ok(new GoalList([.. (await store.ListActiveAsync(ct)).Select(GoalView.Of)]));

    private static async Task<IResult> CreateAsync(CreateGoalRequest? body, IGoalStore store, CancellationToken ct)
    {
        if (body is null)
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyBody);
        }
        switch (Goals.NormalizeTitle(body.Title, out var title))
        {
            case GoalTitleError.Empty:
                return Error(StatusCodes.Status400BadRequest, ApiMessages.EmptyGoalTitle);
            case GoalTitleError.TooLong:
                return Error(StatusCodes.Status400BadRequest, ApiMessages.GoalTitleTooLong);
        }
        if (!Goals.TryParseHorizon(body.Horizon, out var horizon))
        {
            return Error(StatusCodes.Status400BadRequest, ApiMessages.InvalidGoalHorizon);
        }
        var goal = await store.AddAsync(title, horizon, ct);
        return goal is null
            ? Error(StatusCodes.Status409Conflict, ApiMessages.GoalLimitReached)
            : Results.Json(GoalView.Of(goal), statusCode: StatusCodes.Status201Created);
    }

    private static async Task<IResult> ArchiveAsync(string id, IGoalStore store, CancellationToken ct)
    {
        var goal = Guid.TryParse(id, out var key) ? await store.ArchiveAsync(key, ct) : null;
        return goal is null ? Error(StatusCodes.Status404NotFound, ApiMessages.GoalNotFound) : Results.Ok(GoalView.Of(goal));
    }
}
