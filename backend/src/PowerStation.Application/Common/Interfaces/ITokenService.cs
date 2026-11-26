using PowerStation.Domain.Entities;

namespace PowerStation.Application.Common.Interfaces;

public sealed record TokenPair(
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAtUtc);

public readonly record struct RefreshTokenValidationResult(
    bool IsValid,
    long UserId,
    long StationId);

public sealed record SuperAdminTokenResult(
    string AccessToken,
    DateTime AccessTokenExpiresAtUtc);

public interface ITokenService
{
    Task<TokenPair> IssueTokensAsync(User user, CancellationToken ct = default);
    SuperAdminTokenResult GenerateSuperAdminAccessToken(PlatformAdministrator admin);
    Task<RefreshTokenValidationResult> ValidateAndConsumeRefreshTokenAsync(string refreshToken, CancellationToken ct = default);
    Task RevokeAllForUserAsync(long userId, CancellationToken ct = default);
}
