using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Sync;

public sealed record SyncPhoneUpdateItem(
    Guid ClientUuid,
    long SubscriberId,
    string NewPhone,
    string Reason,
    string DeviceId,
    DateTime ChangedAtUtc);

public sealed record SyncMeterReplacementItem(
    Guid ClientUuid,
    long SubscriberId,
    MeterReplacementType ReplacementType,
    string? NewMeterNumber,
    decimal OldMeterFinalReading,
    decimal NewMeterInitialReading,
    string Reason,
    string DeviceId,
    DateTime ReplacedAtUtc);

public sealed record SyncReadingItem(
    Guid ClientUuid,
    long SubscriberId,
    long? BillingCycleId,
    string DeviceId,
    decimal CurrentReading,
    ReadingStatus ReadingStatus,
    decimal? EstimatedConsumption,
    string? Notes,
    DateTime ReadAtUtc);

public sealed record SyncPaymentItem(
    Guid ClientReceiptUuid,
    string LocalReceiptCode,
    long SubscriberId,
    string DeviceId,
    long AmountPaid,
    int PrintCount,
    DateTime CollectedAtUtc);

public sealed record SyncPushCommand(
    IReadOnlyList<SyncReadingItem> Readings,
    IReadOnlyList<SyncPaymentItem> Payments,
    IReadOnlyList<SyncPhoneUpdateItem>? PhoneUpdates = null,
    IReadOnlyList<SyncMeterReplacementItem>? MeterReplacements = null);

public sealed record SyncPushResult(
    IReadOnlyList<Guid> AcknowledgedReadingUuids,
    IReadOnlyList<Guid> AcknowledgedPaymentUuids,
    IReadOnlyList<Guid> FlaggedDuplicateReadingUuids,
    DateTime ServerTimeUtc,
    IReadOnlyList<Guid>? AcknowledgedPhoneUpdateUuids = null,
    IReadOnlyList<Guid>? StalePhoneUpdateUuids = null,
    IReadOnlyList<Guid>? AcknowledgedMeterReplacementUuids = null,
    IReadOnlyList<Guid>? FlaggedAnomalyReadingUuids = null);

public sealed record SyncPullQuery(DateTime? SinceUtc);

public sealed record StationSettingsSyncDto(
    long StationId,
    string Name,
    string Phone,
    long DefaultKwhPrice,
    long WeeklyFixedFee,
    long MinimumCharge,
    long DisconnectionThreshold,
    int MaxOverdueWeeks,
    long? MaxOfflineCashLimit,
    int? MaxOfflineHoursLimit);

public sealed record BillingCycleSyncDto(
    long Id,
    string CycleName,
    long LockedKwhPrice,
    DateTime StartedAtUtc);

public sealed record ZoneSyncDto(long Id, string Name, int SortOrder);

public sealed record SubscriptionPlanSyncDto(
    long Id,
    string Name,
    SubscriptionPlanType PlanType,
    long? CustomKwhPrice,
    long? FixedWeeklyAmount,
    long WeeklyFixedFee,
    long MinimumCharge,
    long DiscountAmount,
    bool IsDefault,
    bool IsActive);

public sealed record SubscriberSyncDto(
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
    DateTime UpdatedAtUtc,
    string? PreviousPhone = null,
    DateTime? PhoneUpdatedAtUtc = null);

public sealed record SyncPullResult(
    StationSettingsSyncDto Station,
    BillingCycleSyncDto? ActiveBillingCycle,
    IReadOnlyList<ZoneSyncDto> Zones,
    IReadOnlyList<SubscriptionPlanSyncDto> SubscriptionPlans,
    IReadOnlyList<SubscriberSyncDto> Subscribers,
    DateTime ServerTimeUtc);
