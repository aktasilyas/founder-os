using FounderOs.Bridge.Application;

namespace FounderOs.Bridge.Api;

public static class PairEndpoints
{
    public static void MapPairEndpoints(this IEndpointRouteBuilder app) =>
        app.MapPost("/api/pair", (PairRequest? body, PairingService pairing) =>
            pairing.Redeem(body?.Code) is { } token
                ? Results.Ok(new PairResponse(token))
                : Results.Json(new ErrorResponse(ApiMessages.WrongPairingCode), statusCode: StatusCodes.Status403Forbidden));
}
