using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using PowerStation.API.Common;
using PowerStation.Application.Features.Sync;

namespace PowerStation.API.Controllers;

[ApiController]
[Authorize]
[EnableRateLimiting(DependencyInjection.SyncRateLimitPolicy)]
[Route("api/v1/sync")]
public sealed class SyncController : ApiControllerBase
{
    private readonly SyncPushHandler _syncPushHandler;
    private readonly SyncPullHandler _syncPullHandler;

    public SyncController(
        SyncPushHandler syncPushHandler,
        SyncPullHandler syncPullHandler)
    {
        _syncPushHandler = syncPushHandler;
        _syncPullHandler = syncPullHandler;
    }

    [HttpPost("push")]
    public async Task<IActionResult> Push([FromBody] SyncPushCommand command, CancellationToken ct) =>
        FromResult(await _syncPushHandler.HandleAsync(command, ct));

    [HttpGet("pull")]
    public async Task<IActionResult> Pull([FromQuery] DateTime? sinceUtc, CancellationToken ct) =>
        FromResult(await _syncPullHandler.HandleAsync(new SyncPullQuery(sinceUtc), ct));
}
