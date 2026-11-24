using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Common.Interfaces;

public readonly record struct SmsOutboxStats(
    int PendingCount,
    int ClaimedCount,
    int FailedCount,
    int SentTodayCount);

public interface IStationRepository
{
    Task<Station?> GetByIdAsync(long stationId, CancellationToken ct = default);
    Task<Station?> GetBySmsGatewayKeyHashAsync(string apiKeyHash, CancellationToken ct = default);
}

public interface IUserRepository
{
    Task<User?> GetByIdAsync(long userId, CancellationToken ct = default);
    Task<User?> GetByPhoneAsync(string normalizedPhone, CancellationToken ct = default);
    Task<IReadOnlyList<User>> GetAllByStationAsync(long stationId, CancellationToken ct = default);
    Task<bool> ExistsByPhoneAsync(long stationId, string normalizedPhone, CancellationToken ct = default);
    Task AddAsync(User user, CancellationToken ct = default);
}

public interface ISubscriptionPlanRepository
{
    Task<SubscriptionPlan?> GetByIdAsync(long planId, CancellationToken ct = default);
    Task<IReadOnlyList<SubscriptionPlan>> GetAllByStationAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(SubscriptionPlan plan, CancellationToken ct = default);
}

public interface IZoneRepository
{
    Task<Zone?> GetByIdAsync(long zoneId, CancellationToken ct = default);
    Task<IReadOnlyList<Zone>> GetAllByStationAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(Zone zone, CancellationToken ct = default);
}

public interface ISubscriberRepository
{
    Task<Subscriber?> GetByIdAsync(long subscriberId, CancellationToken ct = default);
    Task<bool> ExistsByMeterNumberAsync(long stationId, string meterNumber, CancellationToken ct = default);
    Task<IReadOnlyList<Subscriber>> FindByPhoneAsync(long stationId, string normalizedPhone, CancellationToken ct = default);
    Task<IReadOnlyList<Subscriber>> GetUpdatedSinceAsync(long stationId, DateTime? sinceUtc, CancellationToken ct = default);
    Task<IReadOnlyList<Subscriber>> GetAllByStationAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(Subscriber subscriber, CancellationToken ct = default);
    Task AddRangeAsync(IReadOnlyList<Subscriber> subscribers, CancellationToken ct = default);
}

public interface IBillingCycleRepository
{
    Task<BillingCycle?> GetByIdAsync(long billingCycleId, CancellationToken ct = default);
    Task<BillingCycle?> GetOpenCycleAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(BillingCycle billingCycle, CancellationToken ct = default);
}

public interface IMeterReadingRepository
{
    Task<MeterReading?> GetByClientUuidAsync(Guid clientUuid, CancellationToken ct = default);
    Task<bool> ExistsForSubscriberInCycleAsync(long subscriberId, long billingCycleId, CancellationToken ct = default);
    Task<IReadOnlyList<decimal>> GetRecentNormalConsumptionsAsync(long subscriberId, int count, CancellationToken ct = default);
    Task<IReadOnlyList<MeterReading>> GetRecentAnomaliesByStationAsync(long stationId, int take, CancellationToken ct = default);
    Task AddAsync(MeterReading meterReading, CancellationToken ct = default);
}

public interface ISubscriberPhoneHistoryRepository
{
    Task<SubscriberPhoneHistory?> GetByClientUuidAsync(Guid clientUuid, CancellationToken ct = default);
    Task<IReadOnlyList<SubscriberPhoneHistory>> GetBySubscriberAsync(long subscriberId, CancellationToken ct = default);
    Task<IReadOnlyList<SubscriberPhoneHistory>> GetRecentByStationAsync(long stationId, int take, CancellationToken ct = default);
    Task AddAsync(SubscriberPhoneHistory entry, CancellationToken ct = default);
}

public interface IMeterReplacementRepository
{
    Task<MeterReplacement?> GetByClientUuidAsync(Guid clientUuid, CancellationToken ct = default);
    Task<IReadOnlyList<MeterReplacement>> GetBySubscriberAsync(long subscriberId, CancellationToken ct = default);
    Task<IReadOnlyList<MeterReplacement>> GetRecentByStationAsync(long stationId, int take, CancellationToken ct = default);
    Task AddAsync(MeterReplacement replacement, CancellationToken ct = default);
}

public interface IInvoiceRepository
{
    Task<int> CountUnpaidOverdueWeeksAsync(long subscriberId, CancellationToken ct = default);
    Task<IReadOnlyDictionary<long, int>> GetUnpaidOverdueWeeksByStationAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(Invoice invoice, CancellationToken ct = default);
}

public interface IPaymentRepository
{
    Task<Payment?> GetByIdAsync(long paymentId, CancellationToken ct = default);
    Task<Payment?> GetByClientReceiptUuidAsync(Guid clientReceiptUuid, CancellationToken ct = default);
    Task<IReadOnlyList<Payment>> GetUnsettledByEmployeeAsync(long stationId, long employeeUserId, CancellationToken ct = default);
    Task<IReadOnlyList<Payment>> GetUnsettledByStationAsync(long stationId, CancellationToken ct = default);
    Task<IReadOnlyList<Payment>> GetPendingCancellationsByStationAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(Payment payment, CancellationToken ct = default);
}

public interface ILedgerRepository
{
    Task<(IReadOnlyList<LedgerEntry> Items, int TotalCount)> GetBySubscriberAsync(
        long subscriberId,
        int page,
        int pageSize,
        CancellationToken ct = default);

    Task AddAsync(LedgerEntry entry, CancellationToken ct = default);
    Task AddRangeAsync(IReadOnlyList<LedgerEntry> entries, CancellationToken ct = default);
}

public interface ICashSettlementRepository
{
    Task AddAsync(CashSettlement settlement, CancellationToken ct = default);
}

public interface ISmsOutboxRepository
{
    Task<SmsOutboxMessage?> GetByIdAsync(long messageId, CancellationToken ct = default);
    Task<bool> ExistsByReferenceKeyAsync(long stationId, string referenceKey, CancellationToken ct = default);
    Task<IReadOnlyList<SmsOutboxMessage>> GetClaimableBatchAsync(
        long stationId,
        int maxCount,
        DateTime staleClaimCutoffUtc,
        CancellationToken ct = default);
    Task<int> ReroutePendingRecipientPhoneAsync(
        long stationId,
        long subscriberId,
        string normalizedNewPhone,
        CancellationToken ct = default);
    Task<SmsOutboxStats> GetStatsByStationAsync(
        long stationId,
        DateTime startOfUtcDay,
        CancellationToken ct = default);
    Task<IReadOnlyList<SmsOutboxMessage>> GetRecentByStationAsync(
        long stationId,
        SmsStatus? statusFilter,
        int take,
        CancellationToken ct = default);
    Task<int> ResetFailedToPendingAsync(long stationId, CancellationToken ct = default);
    Task AddAsync(SmsOutboxMessage message, CancellationToken ct = default);
}
