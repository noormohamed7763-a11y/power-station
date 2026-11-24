using System.Globalization;
using System.Security.Claims;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Sms;
using PowerStation.Infrastructure.Security;

namespace PowerStation.API.Security;

public sealed class GatewayApiKeyAuthFilter : IAsyncActionFilter
{
    public const string HeaderName = "X-Gateway-Key";
    public const string InvalidGatewayKeyCode = "INVALID_GATEWAY_KEY";

    private readonly IStationRepository _stationRepository;
    private readonly IDateTimeProvider _dateTimeProvider;

    public GatewayApiKeyAuthFilter(
        IStationRepository stationRepository,
        IDateTimeProvider dateTimeProvider)
    {
        _stationRepository = stationRepository;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        DateTime now = _dateTimeProvider.UtcNow;

        if (!context.HttpContext.Request.Headers.TryGetValue(HeaderName, out var rawValues) ||
            string.IsNullOrWhiteSpace(rawValues.ToString()))
        {
            context.Result = new UnauthorizedObjectResult(ApiResponse<object?>.Fail(
                new ApiError(InvalidGatewayKeyCode, "مفتاح بوابة الرسائل (X-Gateway-Key) مفقود."),
                now));
            return;
        }

        string keyHash = RotateSmsGatewayKeyHandler.ComputeSha256Hex(rawValues.ToString());
        var station = await _stationRepository.GetBySmsGatewayKeyHashAsync(
            keyHash,
            context.HttpContext.RequestAborted);

        if (station is null)
        {
            context.Result = new UnauthorizedObjectResult(ApiResponse<object?>.Fail(
                new ApiError(InvalidGatewayKeyCode, "مفتاح بوابة الرسائل (X-Gateway-Key) غير صالح."),
                now));
            return;
        }

        if (!station.IsActive)
        {
            context.Result = new ObjectResult(ApiResponse<object?>.Fail(
                new ApiError(ApplicationErrorCodes.StationInactive, "المحطة غير نشطة."),
                now))
            {
                StatusCode = StatusCodes.Status403Forbidden
            };
            return;
        }

        if (!station.IsLicenseUsable(now))
        {
            context.Result = new ObjectResult(ApiResponse<object?>.Fail(
                new ApiError(ApplicationErrorCodes.StationLicenseExpired, "انتهت صلاحية ترخيص المحطة وفترة السماح."),
                now))
            {
                StatusCode = StatusCodes.Status403Forbidden
            };
            return;
        }

        var claims = new[]
        {
            new Claim(JwtTokenService.StationIdClaimType, station.Id.ToString(CultureInfo.InvariantCulture))
        };
        context.HttpContext.User = new ClaimsPrincipal(new ClaimsIdentity(claims, "SmsGatewayKey"));

        await next();
    }
}
