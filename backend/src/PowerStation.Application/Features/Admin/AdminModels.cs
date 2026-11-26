using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Sms;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Admin;

public sealed record CreateEmployeeCommand(string FullName, string Phone, string Password);

public sealed record EmployeeDto(
    long Id,
    string FullName,
    string Phone,
    UserRole Role,
    bool IsActive,
    DateTime? LastSyncAtUtc);

public sealed record ToggleEmployeeStatusCommand(long EmployeeUserId, bool IsActive);

public sealed record UpdateStationSettingsCommand(
    long DefaultKwhPrice,
    long WeeklyFixedFee,
    long MinimumCharge,
    long DisconnectionThreshold,
    int MaxOverdueWeeks,
    long? MaxOfflineCashLimit,
    int? MaxOfflineHoursLimit);

public sealed record CreateSubscriptionPlanCommand(
    string Name,
    SubscriptionPlanType PlanType,
    long? CustomKwhPrice,
    long? FixedWeeklyAmount,
    long WeeklyFixedFee,
    long MinimumCharge,
    long DiscountAmount,
    bool IsDefault);

public sealed record OpenBillingCycleCommand(string CycleName, long LockedKwhPrice);

public sealed record CloseBillingCycleCommand(long BillingCycleId);

public sealed record EmployeeCustodySummaryDto(
    long EmployeeUserId,
    string FullName,
    string Phone,
    bool IsActive,
    DateTime? LastSyncAtUtc,
    long UnsettledCustodyAmount,
    int UnsettledReceiptsCount,
    int PendingCancellationsCount);

public sealed record PendingCancellationDto(
    long PaymentId,
    string LocalReceiptCode,
    long SubscriberId,
    long CollectedByUserId,
    long AmountPaid,
    string? CancellationReason,
    DateTime CollectedAtUtc);

public sealed record DisconnectionCandidateDto(
    long SubscriberId,
    string FullName,
    string Phone,
    string MeterNumber,
    long CachedBalance,
    int UnpaidOverdueWeeks,
    bool ExceedsDebtThreshold,
    bool ExceedsOverdueWeeks);

public sealed record ReadingAnomalyAlertDto(
    long ReadingId,
    long SubscriberId,
    string SubscriberName,
    string MeterNumber,
    long ReadByUserId,
    string EmployeeName,
    decimal PreviousReading,
    decimal CurrentReading,
    decimal Consumption,
    ReadingAnomalyType AnomalyType,
    string? AnomalyNotes,
    DateTime ReadAtUtc);

public sealed record PhoneChangeAlertDto(
    long HistoryId,
    long SubscriberId,
    string SubscriberName,
    string MeterNumber,
    string OldPhone,
    string NewPhone,
    long ChangedByUserId,
    string EmployeeName,
    string Reason,
    DateTime ChangedAtUtc);

public sealed record MeterReplacementAlertDto(
    long ReplacementId,
    long SubscriberId,
    string SubscriberName,
    string OldMeterNumber,
    string NewMeterNumber,
    MeterReplacementType ReplacementType,
    decimal OldMeterFinalReading,
    decimal NewMeterInitialReading,
    long ReplacedByUserId,
    string EmployeeName,
    string Reason,
    DateTime ReplacedAtUtc);

public sealed record FieldAlertsDto(
    IReadOnlyList<ReadingAnomalyAlertDto> ConsumptionAnomalies,
    IReadOnlyList<PhoneChangeAlertDto> PhoneChanges,
    IReadOnlyList<MeterReplacementAlertDto> MeterReplacements);

public sealed record AdminDashboardDto(
    long TotalUnsettledCustodyAmount,
    IReadOnlyList<EmployeeCustodySummaryDto> EmployeeCustodies,
    IReadOnlyList<PendingCancellationDto> PendingCancellations,
    IReadOnlyList<DisconnectionCandidateDto> DisconnectionList,
    FieldAlertsDto? FieldAlerts = null,
    SmsStatusSummaryDto? SmsStatus = null,
    LicenseSummaryDto? License = null);
