using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Domain.Enums;

namespace PowerStation.API.Controllers;

public sealed record AddExtraFeeRequest(long Amount, string Description);

public sealed record UpdateSubscriberPhoneRequest(
    string NewPhone,
    string Reason,
    string DeviceId = "API",
    Guid? ClientUuid = null,
    DateTime? ChangedAtUtc = null);

public sealed record ReplaceSubscriberMeterRequest(
    MeterReplacementType ReplacementType,
    string? NewMeterNumber,
    decimal OldMeterFinalReading,
    decimal NewMeterInitialReading,
    string Reason,
    string DeviceId = "API",
    Guid? ClientUuid = null,
    DateTime? ReplacedAtUtc = null);

[ApiController]
[Authorize]
[Route("api/v1/subscribers")]
public sealed class SubscribersController : ApiControllerBase
{
    private readonly CreateSubscriberHandler _createSubscriberHandler;
    private readonly GetSubscriberLedgerHandler _getSubscriberLedgerHandler;
    private readonly AddExtraFeeHandler _addExtraFeeHandler;
    private readonly UpdateSubscriberPhoneHandler _updateSubscriberPhoneHandler;
    private readonly ReplaceSubscriberMeterHandler _replaceSubscriberMeterHandler;

    public SubscribersController(
        CreateSubscriberHandler createSubscriberHandler,
        GetSubscriberLedgerHandler getSubscriberLedgerHandler,
        AddExtraFeeHandler addExtraFeeHandler,
        UpdateSubscriberPhoneHandler updateSubscriberPhoneHandler,
        ReplaceSubscriberMeterHandler replaceSubscriberMeterHandler)
    {
        _createSubscriberHandler = createSubscriberHandler;
        _getSubscriberLedgerHandler = getSubscriberLedgerHandler;
        _addExtraFeeHandler = addExtraFeeHandler;
        _updateSubscriberPhoneHandler = updateSubscriberPhoneHandler;
        _replaceSubscriberMeterHandler = replaceSubscriberMeterHandler;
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

    [HttpPut("{id:long}/phone")]
    public async Task<IActionResult> UpdatePhone(
        long id,
        [FromBody] UpdateSubscriberPhoneRequest request,
        CancellationToken ct) =>
        FromResult(await _updateSubscriberPhoneHandler.HandleAsync(
            new UpdateSubscriberPhoneCommand(
                id,
                request.NewPhone,
                request.Reason,
                request.DeviceId,
                request.ClientUuid,
                request.ChangedAtUtc),
            ct));

    [HttpGet("{id:long}/phone-history")]
    public async Task<IActionResult> GetPhoneHistory(long id, CancellationToken ct) =>
        FromResult(await _updateSubscriberPhoneHandler.GetHistoryAsync(id, ct));

    [HttpPost("{id:long}/meter-replacement")]
    public async Task<IActionResult> ReplaceMeter(
        long id,
        [FromBody] ReplaceSubscriberMeterRequest request,
        CancellationToken ct) =>
        FromResult(await _replaceSubscriberMeterHandler.HandleAsync(
            new ReplaceSubscriberMeterCommand(
                id,
                request.ReplacementType,
                request.NewMeterNumber,
                request.OldMeterFinalReading,
                request.NewMeterInitialReading,
                request.Reason,
                request.DeviceId,
                request.ClientUuid,
                request.ReplacedAtUtc),
            ct));

    [HttpGet("{id:long}/meter-replacements")]
    public async Task<IActionResult> GetMeterReplacements(long id, CancellationToken ct) =>
        FromResult(await _replaceSubscriberMeterHandler.GetReplacementsAsync(id, ct));
}
