using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.API.Security;
using PowerStation.Application.Features.Sms;

namespace PowerStation.API.Controllers;

public sealed record ClaimSmsBatchRequest(int MaxBatchSize = 5);

public sealed record AcknowledgeSmsRequest(bool Sent, string? ErrorMessage = null);

[ApiController]
[AllowAnonymous]
[ServiceFilter(typeof(GatewayApiKeyAuthFilter))]
[Route("api/v1/sms-gateway")]
public sealed class SmsGatewayController : ApiControllerBase
{
    private readonly ClaimSmsBatchHandler _claimSmsBatchHandler;
    private readonly AcknowledgeSmsResultHandler _acknowledgeSmsResultHandler;

    public SmsGatewayController(
        ClaimSmsBatchHandler claimSmsBatchHandler,
        AcknowledgeSmsResultHandler acknowledgeSmsResultHandler)
    {
        _claimSmsBatchHandler = claimSmsBatchHandler;
        _acknowledgeSmsResultHandler = acknowledgeSmsResultHandler;
    }

    [HttpGet("ping")]
    public async Task<IActionResult> Ping(CancellationToken ct) =>
        FromResult(await _claimSmsBatchHandler.PingAsync(ct));

    [HttpPost("claim")]
    public async Task<IActionResult> Claim(
        [FromBody] ClaimSmsBatchRequest? request,
        CancellationToken ct) =>
        FromResult(await _claimSmsBatchHandler.HandleAsync(
            new ClaimSmsBatchCommand(request?.MaxBatchSize ?? 5),
            ct));

    [HttpPost("{id:long}/ack")]
    public async Task<IActionResult> Acknowledge(
        long id,
        [FromBody] AcknowledgeSmsRequest request,
        CancellationToken ct) =>
        FromResult(await _acknowledgeSmsResultHandler.HandleAsync(
            new AcknowledgeSmsCommand(id, request.Sent, request.ErrorMessage),
            ct));
}
