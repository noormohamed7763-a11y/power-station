using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Subscribers;

public sealed record CreateSubscriberCommand(
    long ZoneId,
    long SubscriptionPlanId,
    int RouteSequence,
    string FullName,
    string Phone,
    string MeterNumber,
    decimal InitialMeterReading,
    long OpeningBalance = 0L);

public sealed record AddExtraFeeCommand(
    long SubscriberId,
    long Amount,
    string Description);

public sealed record GetSubscriberLedgerQuery(
    long SubscriberId,
    int Page = 1,
    int PageSize = 50);

public sealed record SubscriberDto(
    long Id,
    long ZoneId,
    long SubscriptionPlanId,
    int RouteSequence,
    string FullName,
    string NormalizedName,
    string Phone,
    string MeterNumber,
    decimal LastMeterReading,
    long CachedBalance,
    ServiceStatus ServiceStatus,
    string? PreviousPhone = null,
    DateTime? PhoneUpdatedAtUtc = null);

public sealed record LedgerEntryDto(
    long Id,
    LedgerEntryType EntryType,
    long? ReferenceId,
    long Amount,
    long BalanceAfter,
    long CreatedByUserId,
    string Description,
    DateTime CreatedAtUtc);

public sealed record UpdateSubscriberPhoneCommand(
    long SubscriberId,
    string NewPhone,
    string Reason,
    string DeviceId = "API",
    Guid? ClientUuid = null,
    DateTime? ChangedAtUtc = null);

public sealed record SharedPhoneSubscriberDto(
    long SubscriberId,
    string FullName,
    string MeterNumber);

public sealed record UpdateSubscriberPhoneResultDto(
    long SubscriberId,
    bool Updated,
    string CurrentPhone,
    string? PreviousPhone,
    DateTime? PhoneUpdatedAtUtc,
    IReadOnlyList<SharedPhoneSubscriberDto> SharedWithOtherMeters);

public sealed record SubscriberPhoneHistoryDto(
    long Id,
    Guid ClientUuid,
    string OldPhone,
    string NewPhone,
    long ChangedByUserId,
    string DeviceId,
    string Reason,
    DateTime ChangedAtUtc,
    DateTime SyncedAtUtc);

public sealed record ReplaceSubscriberMeterCommand(
    long SubscriberId,
    MeterReplacementType ReplacementType,
    string? NewMeterNumber,
    decimal OldMeterFinalReading,
    decimal NewMeterInitialReading,
    string Reason,
    string DeviceId = "API",
    Guid? ClientUuid = null,
    DateTime? ReplacedAtUtc = null);

public sealed record MeterReplacementDto(
    long Id,
    Guid ClientUuid,
    long SubscriberId,
    string OldMeterNumber,
    string NewMeterNumber,
    MeterReplacementType ReplacementType,
    decimal OldMeterFinalReading,
    decimal NewMeterInitialReading,
    long ReplacedByUserId,
    string DeviceId,
    string Reason,
    DateTime ReplacedAtUtc,
    DateTime SyncedAtUtc);
