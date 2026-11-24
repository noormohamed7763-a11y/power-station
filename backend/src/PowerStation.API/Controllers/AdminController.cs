using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Custody;

namespace PowerStation.API.Controllers;

public sealed record ToggleStatusRequest(bool IsActive);

[ApiController]
[Authorize(Roles = "Admin")]
[Route("api/v1/admin")]
public sealed class AdminController : ApiControllerBase
{
    private readonly CreateEmployeeHandler _createEmployeeHandler;
    private readonly ToggleEmployeeStatusHandler _toggleEmployeeStatusHandler;
    private readonly UpdateStationSettingsHandler _updateStationSettingsHandler;
    private readonly ManageSubscriptionPlanHandler _manageSubscriptionPlanHandler;
    private readonly ManageBillingCycleHandler _manageBillingCycleHandler;
    private readonly GetAdminDashboardHandler _getAdminDashboardHandler;
    private readonly SettleEmployeeCustodyHandler _settleEmployeeCustodyHandler;
    private readonly ApprovePaymentCancellationHandler _approvePaymentCancellationHandler;

    public AdminController(
        CreateEmployeeHandler createEmployeeHandler,
        ToggleEmployeeStatusHandler toggleEmployeeStatusHandler,
        UpdateStationSettingsHandler updateStationSettingsHandler,
        ManageSubscriptionPlanHandler manageSubscriptionPlanHandler,
        ManageBillingCycleHandler manageBillingCycleHandler,
        GetAdminDashboardHandler getAdminDashboardHandler,
        SettleEmployeeCustodyHandler settleEmployeeCustodyHandler,
        ApprovePaymentCancellationHandler approvePaymentCancellationHandler)
    {
        _createEmployeeHandler = createEmployeeHandler;
        _toggleEmployeeStatusHandler = toggleEmployeeStatusHandler;
        _updateStationSettingsHandler = updateStationSettingsHandler;
        _manageSubscriptionPlanHandler = manageSubscriptionPlanHandler;
        _manageBillingCycleHandler = manageBillingCycleHandler;
        _getAdminDashboardHandler = getAdminDashboardHandler;
        _settleEmployeeCustodyHandler = settleEmployeeCustodyHandler;
        _approvePaymentCancellationHandler = approvePaymentCancellationHandler;
    }

    [HttpPost("users")]
    public async Task<IActionResult> CreateEmployee([FromBody] CreateEmployeeCommand command, CancellationToken ct) =>
        FromResult(await _createEmployeeHandler.HandleAsync(command, ct));

    [HttpPatch("users/{id:long}/status")]
    public async Task<IActionResult> ToggleEmployeeStatus(
        long id,
        [FromBody] ToggleStatusRequest request,
        CancellationToken ct) =>
        FromResult(await _toggleEmployeeStatusHandler.HandleAsync(
            new ToggleEmployeeStatusCommand(id, request.IsActive),
            ct));

    [HttpPut("station/settings")]
    public async Task<IActionResult> UpdateStationSettings(
        [FromBody] UpdateStationSettingsCommand command,
        CancellationToken ct) =>
        FromResult(await _updateStationSettingsHandler.HandleAsync(command, ct));

    [HttpPost("plans")]
    public async Task<IActionResult> CreatePlan(
        [FromBody] CreateSubscriptionPlanCommand command,
        CancellationToken ct) =>
        FromResult(await _manageSubscriptionPlanHandler.CreateAsync(command, ct));

    [HttpPost("cycles")]
    public async Task<IActionResult> OpenCycle(
        [FromBody] OpenBillingCycleCommand command,
        CancellationToken ct) =>
        FromResult(await _manageBillingCycleHandler.OpenAsync(command, ct));

    [HttpPost("cycles/{id:long}/close")]
    public async Task<IActionResult> CloseCycle(long id, CancellationToken ct) =>
        FromResult(await _manageBillingCycleHandler.CloseAsync(
            new CloseBillingCycleCommand(id),
            ct));

    [HttpGet("dashboard")]
    public async Task<IActionResult> GetDashboard(CancellationToken ct) =>
        FromResult(await _getAdminDashboardHandler.HandleAsync(ct));

    [HttpPost("custody/settle")]
    public async Task<IActionResult> SettleCustody(
        [FromBody] SettleEmployeeCustodyCommand command,
        CancellationToken ct) =>
        FromResult(await _settleEmployeeCustodyHandler.HandleAsync(command, ct));

    [HttpPost("payments/{id:long}/approve-cancel")]
    public async Task<IActionResult> ApproveCancellation(long id, CancellationToken ct) =>
        FromResult(await _approvePaymentCancellationHandler.HandleAsync(
            new ApprovePaymentCancellationCommand(id),
            ct));
}
