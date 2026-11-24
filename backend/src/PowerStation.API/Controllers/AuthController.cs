using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using PowerStation.API.Common;
using PowerStation.Application.Features.Auth;

namespace PowerStation.API.Controllers;

[ApiController]
[Route("api/v1/auth")]
public sealed class AuthController : ApiControllerBase
{
    private readonly LoginHandler _loginHandler;
    private readonly RefreshTokenHandler _refreshTokenHandler;

    public AuthController(
        LoginHandler loginHandler,
        RefreshTokenHandler refreshTokenHandler)
    {
        _loginHandler = loginHandler;
        _refreshTokenHandler = refreshTokenHandler;
    }

    [AllowAnonymous]
    [EnableRateLimiting(DependencyInjection.AuthLoginRateLimitPolicy)]
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginCommand command, CancellationToken ct) =>
        FromResult(await _loginHandler.HandleAsync(command, ct));

    [AllowAnonymous]
    [EnableRateLimiting(DependencyInjection.AuthLoginRateLimitPolicy)]
    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh([FromBody] RefreshTokenCommand command, CancellationToken ct) =>
        FromResult(await _refreshTokenHandler.HandleAsync(command, ct));
}
