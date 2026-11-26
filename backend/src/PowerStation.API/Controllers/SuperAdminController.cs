using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using PowerStation.API.Common;
using PowerStation.Application.Features.SuperAdmin;
using PowerStation.Infrastructure.Security;

namespace PowerStation.API.Controllers;

public sealed record UpdateStationLicenseRequest(DateTime NewLicenseExpiresAtUtc, bool Reactivate = true);

public sealed record ToggleStationStatusRequest(bool IsActive);

[ApiController]
[Route("api/v1/super-admin")]
public sealed class SuperAdminController : ApiControllerBase
{
    private readonly SuperAdminLoginHandler _loginHandler;
    private readonly ListStationsOverviewHandler _listStationsHandler;
    private readonly ProvisionStationHandler _provisionStationHandler;
    private readonly UpdateStationLicenseHandler _updateLicenseHandler;
    private readonly ToggleStationStatusHandler _toggleStatusHandler;

    public SuperAdminController(
        SuperAdminLoginHandler loginHandler,
        ListStationsOverviewHandler listStationsHandler,
        ProvisionStationHandler provisionStationHandler,
        UpdateStationLicenseHandler updateLicenseHandler,
        ToggleStationStatusHandler toggleStatusHandler)
    {
        _loginHandler = loginHandler;
        _listStationsHandler = listStationsHandler;
        _provisionStationHandler = provisionStationHandler;
        _updateLicenseHandler = updateLicenseHandler;
        _toggleStatusHandler = toggleStatusHandler;
    }

    [AllowAnonymous]
    [EnableRateLimiting(DependencyInjection.AuthLoginRateLimitPolicy)]
    [HttpPost("auth/login")]
    public async Task<IActionResult> Login([FromBody] SuperAdminLoginCommand command, CancellationToken ct) =>
        FromResult(await _loginHandler.HandleAsync(command, ct));

    [Authorize(Roles = JwtTokenService.SuperAdminRoleName)]
    [HttpGet("stations")]
    public async Task<IActionResult> ListStations(CancellationToken ct) =>
        FromResult(await _listStationsHandler.HandleAsync(ct));

    [Authorize(Roles = JwtTokenService.SuperAdminRoleName)]
    [HttpPost("stations")]
    public async Task<IActionResult> ProvisionStation(
        [FromBody] ProvisionStationCommand command,
        CancellationToken ct) =>
        FromResult(await _provisionStationHandler.HandleAsync(command, ct));

    [Authorize(Roles = JwtTokenService.SuperAdminRoleName)]
    [HttpPut("stations/{id:long}/license")]
    public async Task<IActionResult> UpdateLicense(
        long id,
        [FromBody] UpdateStationLicenseRequest request,
        CancellationToken ct) =>
        FromResult(await _updateLicenseHandler.HandleAsync(
            new UpdateStationLicenseCommand(id, request.NewLicenseExpiresAtUtc, request.Reactivate),
            ct));

    [Authorize(Roles = JwtTokenService.SuperAdminRoleName)]
    [HttpPatch("stations/{id:long}/status")]
    public async Task<IActionResult> ToggleStatus(
        long id,
        [FromBody] ToggleStationStatusRequest request,
        CancellationToken ct) =>
        FromResult(await _toggleStatusHandler.HandleAsync(
            new ToggleStationStatusCommand(id, request.IsActive),
            ct));
}
