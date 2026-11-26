using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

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

    [AllowAnonymous]
    [HttpGet("live")]
    public IActionResult GetLiveness()
    {
        var dto = new HealthStatusDto(Status: "Alive", Database: "NotChecked");
        return Ok(ApiResponse<HealthStatusDto>.Ok(dto));
    }

    [AllowAnonymous]
    [HttpGet("ready")]
    public async Task<IActionResult> GetReadiness(CancellationToken ct)
    {
        bool connected = await _databaseHealthChecker.CanConnectAsync(ct);
        if (!connected)
        {
            return StatusCode(
                StatusCodes.Status503ServiceUnavailable,
                ApiResponse<HealthStatusDto>.Fail(new ApiError(
                    "DATABASE_UNAVAILABLE",
                    "قاعدة البيانات غير متاحة حالياً.")));
        }

        var dto = new HealthStatusDto(Status: "Ready", Database: "Connected");
        return Ok(ApiResponse<HealthStatusDto>.Ok(dto));
    }
}
