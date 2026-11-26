using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Auth;

public sealed record LoginCommand(string Phone, string Password);

public sealed record RefreshTokenCommand(string RefreshToken);

public sealed record AuthenticatedUserDto(
    long UserId,
    long StationId,
    string FullName,
    string Phone,
    UserRole Role);

public sealed record AuthResponse(
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAtUtc,
    AuthenticatedUserDto User,
    LicenseSummaryDto? License = null);
