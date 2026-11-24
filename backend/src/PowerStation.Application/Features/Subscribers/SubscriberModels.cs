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
    ServiceStatus ServiceStatus);

public sealed record LedgerEntryDto(
    long Id,
    LedgerEntryType EntryType,
    long? ReferenceId,
    long Amount,
    long BalanceAfter,
    long CreatedByUserId,
    string Description,
    DateTime CreatedAtUtc);
