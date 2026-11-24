using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Domain.Enums;
using PowerStation.Infrastructure.Security;

namespace PowerStation.API.Security;

public sealed class HttpContextTenantProvider : ICurrentTenantProvider
{
    private readonly IHttpContextAccessor _httpContextAccessor;

    public HttpContextTenantProvider(IHttpContextAccessor httpContextAccessor)
    {
        _httpContextAccessor = httpContextAccessor;
    }

    public bool IsAuthenticated =>
        _httpContextAccessor.HttpContext?.User.Identity?.IsAuthenticated == true;

    public long StationId => ParseLongClaim(JwtTokenService.StationIdClaimType);

    public long UserId
    {
        get
        {
            long sub = ParseLongClaim(JwtRegisteredClaimNames.Sub);
            return sub > 0 ? sub : ParseLongClaim(ClaimTypes.NameIdentifier);
        }
    }

    public UserRole Role
    {
        get
        {
            string? roleValue = _httpContextAccessor.HttpContext?.User.FindFirstValue(ClaimTypes.Role)
                ?? _httpContextAccessor.HttpContext?.User.FindFirstValue("role");

            return Enum.TryParse<UserRole>(roleValue, ignoreCase: true, out var role)
                ? role
                : UserRole.Employee;
        }
    }

    private long ParseLongClaim(string claimType)
    {
        string? raw = _httpContextAccessor.HttpContext?.User.FindFirstValue(claimType);
        return long.TryParse(raw, out long value) ? value : 0L;
    }
}
