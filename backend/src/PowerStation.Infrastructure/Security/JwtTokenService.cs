using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Domain.Entities;
using PowerStation.Infrastructure.Persistence;
using PowerStation.Infrastructure.Persistence.Entities;

namespace PowerStation.Infrastructure.Security;

public sealed class JwtTokenService : ITokenService
{
    public const string StationIdClaimType = "station_id";
    public const string NameClaimType = "name";
    public const string SuperAdminRoleName = "SuperAdmin";

    private readonly AppDbContext _db;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly JwtOptions _options;

    public JwtTokenService(
        AppDbContext db,
        IDateTimeProvider dateTimeProvider,
        IOptions<JwtOptions> options)
    {
        _db = db;
        _dateTimeProvider = dateTimeProvider;
        _options = options.Value;
    }

    public async Task<TokenPair> IssueTokensAsync(User user, CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;
        DateTime accessExpiresAt = now.AddMinutes(_options.AccessTokenMinutes);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id.ToString(System.Globalization.CultureInfo.InvariantCulture)),
            new(StationIdClaimType, user.StationId.ToString(System.Globalization.CultureInfo.InvariantCulture)),
            new(ClaimTypes.Role, user.Role.ToString()),
            new("role", user.Role.ToString()),
            new(NameClaimType, user.FullName),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N"))
        };

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.SigningKey));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: _options.Issuer,
            audience: _options.Audience,
            claims: claims,
            notBefore: now,
            expires: accessExpiresAt,
            signingCredentials: credentials);

        string accessToken = new JwtSecurityTokenHandler().WriteToken(token);
        string rawRefreshToken = GenerateSecureRandomToken();
        string refreshTokenHash = ComputeSha256Hex(rawRefreshToken);

        var record = new RefreshTokenRecord
        {
            UserId = user.Id,
            StationId = user.StationId,
            TokenHash = refreshTokenHash,
            CreatedAtUtc = now,
            ExpiresAtUtc = now.AddDays(_options.RefreshTokenDays)
        };

        await _db.RefreshTokens.AddAsync(record, ct);
        await _db.SaveChangesAsync(ct);

        return new TokenPair(accessToken, rawRefreshToken, accessExpiresAt);
    }

    public SuperAdminTokenResult GenerateSuperAdminAccessToken(PlatformAdministrator admin)
    {
        ArgumentNullException.ThrowIfNull(admin);

        DateTime now = _dateTimeProvider.UtcNow;
        DateTime accessExpiresAt = now.AddMinutes(_options.AccessTokenMinutes);

        // Intentionally NO station_id claim so SuperAdmin tokens never match station Global Query Filters
        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, admin.Id.ToString(System.Globalization.CultureInfo.InvariantCulture)),
            new(ClaimTypes.Role, SuperAdminRoleName),
            new("role", SuperAdminRoleName),
            new(NameClaimType, admin.FullName),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N"))
        };

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.SigningKey));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: _options.Issuer,
            audience: _options.Audience,
            claims: claims,
            notBefore: now,
            expires: accessExpiresAt,
            signingCredentials: credentials);

        string accessToken = new JwtSecurityTokenHandler().WriteToken(token);
        return new SuperAdminTokenResult(accessToken, accessExpiresAt);
    }

    public async Task<RefreshTokenValidationResult> ValidateAndConsumeRefreshTokenAsync(
        string refreshToken,
        CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;
        string tokenHash = ComputeSha256Hex(refreshToken);

        // Explicitly unauthenticated RefreshToken lookup
        var record = await _db.RefreshTokens
            .FirstOrDefaultAsync(t => t.TokenHash == tokenHash, ct);

        if (record is null || !record.IsActive(now))
        {
            return new RefreshTokenValidationResult(false, 0L, 0L);
        }

        // Rotate: consume this refresh token immediately so it cannot be replayed
        record.RevokedAtUtc = now;
        await _db.SaveChangesAsync(ct);

        return new RefreshTokenValidationResult(true, record.UserId, record.StationId);
    }

    public async Task RevokeAllForUserAsync(long userId, CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;

        var activeTokens = await _db.RefreshTokens
            .Where(t => t.UserId == userId && t.RevokedAtUtc == null)
            .ToListAsync(ct);

        foreach (var token in activeTokens)
        {
            token.RevokedAtUtc = now;
        }
    }

    private static string GenerateSecureRandomToken()
    {
        byte[] bytes = RandomNumberGenerator.GetBytes(64);
        return Convert.ToBase64String(bytes);
    }

    private static string ComputeSha256Hex(string value)
    {
        byte[] hash = SHA256.HashData(Encoding.UTF8.GetBytes(value));
        return Convert.ToHexString(hash);
    }
}
