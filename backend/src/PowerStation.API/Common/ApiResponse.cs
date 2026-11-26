using Microsoft.AspNetCore.Mvc;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.API.Common;

public sealed record ApiResponse<T>(
    bool Success,
    T? Data,
    ApiError? Error,
    DateTime ServerTimeUtc)
{
    public static ApiResponse<T> Ok(T data, DateTime? serverTimeUtc = null) =>
        new(true, data, null, serverTimeUtc ?? DateTime.UtcNow);

    public static ApiResponse<T> Fail(ApiError error, DateTime? serverTimeUtc = null) =>
        new(false, default, error, serverTimeUtc ?? DateTime.UtcNow);
}

public abstract class ApiControllerBase : ControllerBase
{
    private DateTime CurrentServerTimeUtc =>
        HttpContext?.RequestServices.GetService<IDateTimeProvider>()?.UtcNow ?? DateTime.UtcNow;

    protected IActionResult FromResult<T>(Result<T> result)
    {
        if (result.IsSuccess)
        {
            return Ok(ApiResponse<T>.Ok(result.Value!, CurrentServerTimeUtc));
        }

        return MapFailure(result.Error!);
    }

    protected IActionResult FromResult(Result result)
    {
        if (result.IsSuccess)
        {
            return Ok(ApiResponse<object?>.Ok(null, CurrentServerTimeUtc));
        }

        return MapFailure(result.Error!);
    }

    private IActionResult MapFailure(ApiError error)
    {
        int statusCode = error.Code switch
        {
            ApplicationErrorCodes.InvalidCredentials or
            ApplicationErrorCodes.InvalidRefreshToken or
            ApplicationErrorCodes.UserInactive or
            ApplicationErrorCodes.PlatformAdminInactive => StatusCodes.Status401Unauthorized,

            ApplicationErrorCodes.Forbidden or
            ApplicationErrorCodes.StationInactive or
            ApplicationErrorCodes.StationSuspended or
            ApplicationErrorCodes.StationLicenseExpired => StatusCodes.Status403Forbidden,

            ApplicationErrorCodes.NotFound => StatusCodes.Status404NotFound,

            ApplicationErrorCodes.DuplicateEntry => StatusCodes.Status409Conflict,

            _ => StatusCodes.Status400BadRequest
        };

        return StatusCode(statusCode, ApiResponse<object?>.Fail(error, CurrentServerTimeUtc));
    }
}
