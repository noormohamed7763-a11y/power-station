using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Features.Sms;
using PowerStation.Domain.Enums;

namespace PowerStation.API.Controllers;

[ApiController]
[Authorize(Roles = "Admin")]
[Route("api/v1/admin/sms")]
public sealed class AdminSmsController : ApiControllerBase
{
    private readonly ManageSmsOutboxHandler _manageSmsOutboxHandler;
    private readonly RotateSmsGatewayKeyHandler _rotateSmsGatewayKeyHandler;
    private readonly EnqueueDisconnectionWarningsHandler _enqueueDisconnectionWarningsHandler;

    public AdminSmsController(
        ManageSmsOutboxHandler manageSmsOutboxHandler,
        RotateSmsGatewayKeyHandler rotateSmsGatewayKeyHandler,
        EnqueueDisconnectionWarningsHandler enqueueDisconnectionWarningsHandler)
    {
        _manageSmsOutboxHandler = manageSmsOutboxHandler;
        _rotateSmsGatewayKeyHandler = rotateSmsGatewayKeyHandler;
        _enqueueDisconnectionWarningsHandler = enqueueDisconnectionWarningsHandler;
    }

    [HttpGet("overview")]
    public async Task<IActionResult> GetOverview(
        [FromQuery] SmsStatus? status = null,
        [FromQuery] int take = 50,
        CancellationToken ct = default) =>
        FromResult(await _manageSmsOutboxHandler.GetOverviewAsync(status, take, ct));

    [HttpPut("settings")]
    public async Task<IActionResult> UpdateSettings(
        [FromBody] UpdateSmsSettingsCommand command,
        CancellationToken ct) =>
        FromResult(await _manageSmsOutboxHandler.UpdateSettingsAsync(command, ct));

    [HttpPost("gateway-key/rotate")]
    public async Task<IActionResult> RotateGatewayKey(CancellationToken ct) =>
        FromResult(await _rotateSmsGatewayKeyHandler.HandleAsync(ct));

    [HttpPost("gateway/resume")]
    public async Task<IActionResult> ResumeGateway(CancellationToken ct) =>
        FromResult(await _manageSmsOutboxHandler.ResumeGatewayAsync(ct));

    [HttpPost("retry-failed")]
    public async Task<IActionResult> RetryFailed(CancellationToken ct) =>
        FromResult(await _manageSmsOutboxHandler.RetryFailedAsync(ct));

    [HttpPost("disconnection-warnings")]
    public async Task<IActionResult> EnqueueDisconnectionWarnings(CancellationToken ct) =>
        FromResult(await _enqueueDisconnectionWarningsHandler.HandleAsync(ct));
}
