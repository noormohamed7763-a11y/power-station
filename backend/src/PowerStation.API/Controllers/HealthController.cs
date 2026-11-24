using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;

namespace PowerStation.API.Controllers;

public sealed record HealthStatusDto(string Status, string Database);

[ApiController]
[Route("api/v1/health")]
public sealed class HealthController : ApiControllerBase
{
    private readonly IDatabaseHealthChecker _databaseHealthChecker;

    public HealthController(IDatabaseHealthChecker databaseHealthChecker)
    {
        _databaseHealthChecker = databaseHealthChecker;
    }

    [AllowAnonymous]
    [HttpGet]
    public async Task<IActionResult> GetHealth(CancellationToken ct)
    {
        bool connected = await _databaseHealthChecker.CanConnectAsync(ct);
        var dto = new HealthStatusDto(
            Status: connected ? "Healthy" : "Degraded",
            Database: connected ? "Connected" : "Disconnected");

        return Ok(ApiResponse<HealthStatusDto>.Ok(dto));
    }
}
