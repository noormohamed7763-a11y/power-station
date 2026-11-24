namespace PowerStation.Application.Features.Custody;

public sealed record RequestPaymentCancellationCommand(long PaymentId, string Reason);

public sealed record ApprovePaymentCancellationCommand(long PaymentId);

public sealed record SettleEmployeeCustodyCommand(long EmployeeUserId, string? Notes);

public sealed record SettlementResultDto(
    long SettlementId,
    long EmployeeUserId,
    long TotalCollectedAmount,
    int ReceiptsCount,
    DateTime SettledAtUtc);
