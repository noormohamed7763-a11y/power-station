using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Features.Subscribers;

namespace PowerStation.API.Controllers;

public sealed record AddExtraFeeRequest(long Amount, string Description);

[ApiController]
[Authorize]
[Route("api/v1/subscribers")]
public sealed class SubscribersController : ApiControllerBase
{
    private readonly CreateSubscriberHandler _createSubscriberHandler;
    private readonly GetSubscriberLedgerHandler _getSubscriberLedgerHandler;
    private readonly AddExtraFeeHandler _addExtraFeeHandler;

    public SubscribersController(
        CreateSubscriberHandler createSubscriberHandler,
        GetSubscriberLedgerHandler getSubscriberLedgerHandler,
        AddExtraFeeHandler addExtraFeeHandler)
    {
        _createSubscriberHandler = createSubscriberHandler;
        _getSubscriberLedgerHandler = getSubscriberLedgerHandler;
        _addExtraFeeHandler = addExtraFeeHandler;
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateSubscriberCommand command, CancellationToken ct) =>
        FromResult(await _createSubscriberHandler.HandleAsync(command, ct));

    [HttpGet("{id:long}/ledger")]
    public async Task<IActionResult> GetLedger(
        long id,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 50,
        CancellationToken ct = default) =>
        FromResult(await _getSubscriberLedgerHandler.HandleAsync(
            new GetSubscriberLedgerQuery(id, page, pageSize),
            ct));

    [Authorize(Roles = "Admin")]
    [HttpPost("{id:long}/extra-fee")]
    public async Task<IActionResult> AddExtraFee(
        long id,
        [FromBody] AddExtraFeeRequest request,
        CancellationToken ct) =>
        FromResult(await _addExtraFeeHandler.HandleAsync(
            new AddExtraFeeCommand(id, request.Amount, request.Description),
            ct));
}
