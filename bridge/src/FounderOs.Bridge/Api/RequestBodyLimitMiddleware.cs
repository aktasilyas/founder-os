namespace FounderOs.Bridge.Api;

public sealed class RequestBodyLimitMiddleware(RequestDelegate next)
{
    public Task InvokeAsync(HttpContext context)
    {
        if (context.Request.ContentLength is > ApiMessages.MaxRequestBodyBytes)
        {
            context.Response.StatusCode = StatusCodes.Status413PayloadTooLarge;
            return context.Response.WriteAsJsonAsync(new ErrorResponse(ApiMessages.RequestBodyTooLarge));
        }

        return next(context);
    }
}
