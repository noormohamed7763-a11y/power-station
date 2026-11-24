using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Features.Custody;

namespace PowerStation.API.Controllers;

public sealed record CancelPaymentRequest(string Reason);

[ApiController]
[Authorize]
[Route("api/v1/payments")]
public sealed class PaymentsController : ApiControllerBase
{
    private readonly RequestPaymentCancellationHandler _requestCancellationHandler;

    public PaymentsController(RequestPaymentCancellationHandler requestCancellationHandler)
    {
        _requestCancellationHandler = requestCancellationHandler;
    }

    [HttpPost("{uuid:guid}/cancel-request")]
    public async Task<IActionResult> RequestCancellation(
        Guid uuid,
        [FromBody] CancelPaymentRequest request,
        CancellationToken ct) =>
        FromResult(await _requestCancellationHandler.HandleByUuidAsync(uuid, request.Reason, ct));
}
