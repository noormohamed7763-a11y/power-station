using Microsoft.EntityFrameworkCore;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Infrastructure.Persistence.Repositories;

public sealed class MeterReadingRepository : IMeterReadingRepository
{
    private readonly AppDbContext _db;

    public MeterReadingRepository(AppDbContext db) => _db = db;

    public Task<MeterReading?> GetByClientUuidAsync(Guid clientUuid, CancellationToken ct = default) =>
        _db.MeterReadings.AsNoTracking().FirstOrDefaultAsync(r => r.ClientUuid == clientUuid, ct);

    public Task<bool> ExistsForSubscriberInCycleAsync(long subscriberId, long billingCycleId, CancellationToken ct = default) =>
        _db.MeterReadings.AnyAsync(
            r => r.SubscriberId == subscriberId && r.BillingCycleId == billingCycleId,
            ct);

    public async Task<IReadOnlyList<decimal>> GetRecentNormalConsumptionsAsync(
        long subscriberId,
        int count,
        CancellationToken ct = default) =>
        await _db.MeterReadings
            .AsNoTracking()
            .Where(r =>
                r.SubscriberId == subscriberId &&
                r.ReadingStatus == ReadingStatus.Normal &&
                r.AnomalyType != ReadingAnomalyType.DuplicateCycleReading)
            .OrderByDescending(r => r.ReadAtUtc)
            .Take(count)
            .Select(r => r.Consumption)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<MeterReading>> GetRecentAnomaliesByStationAsync(
        long stationId,
        int take,
        CancellationToken ct = default) =>
        await _db.MeterReadings
            .AsNoTracking()
            .Where(r => r.StationId == stationId && r.AnomalyType != ReadingAnomalyType.None)
            .OrderByDescending(r => r.ReadAtUtc)
            .ThenByDescending(r => r.Id)
            .Take(take)
            .ToListAsync(ct);

    public Task AddAsync(MeterReading meterReading, CancellationToken ct = default) =>
        _db.MeterReadings.AddAsync(meterReading, ct).AsTask();
}

public sealed class InvoiceRepository : IInvoiceRepository
{
    private readonly AppDbContext _db;

    public InvoiceRepository(AppDbContext db) => _db = db;

    public async Task<int> CountUnpaidOverdueWeeksAsync(long subscriberId, CancellationToken ct = default)
    {
        var subscriber = await _db.Subscribers
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == subscriberId, ct);

        if (subscriber is null || subscriber.CachedBalance <= 0L)
        {
            return 0;
        }

        var invoiceTotals = await _db.Invoices
            .AsNoTracking()
            .Where(i => i.SubscriberId == subscriberId && i.TotalInvoiceAmount > 0L)
            .OrderByDescending(i => i.CreatedAtUtc)
            .Select(i => i.TotalInvoiceAmount)
            .ToListAsync(ct);

        return CountOverdueFromRecentInvoices(subscriber.CachedBalance, invoiceTotals);
    }

    public async Task<IReadOnlyDictionary<long, int>> GetUnpaidOverdueWeeksByStationAsync(
        long stationId,
        CancellationToken ct = default)
    {
        var debtors = await _db.Subscribers
            .AsNoTracking()
            .Where(s => s.StationId == stationId && s.CachedBalance > 0L)
            .Select(s => new { s.Id, s.CachedBalance })
            .ToListAsync(ct);

        if (debtors.Count == 0)
        {
            return new Dictionary<long, int>();
        }

        var debtorIds = debtors.Select(d => d.Id).ToList();
        var invoices = await _db.Invoices
            .AsNoTracking()
            .Where(i => i.StationId == stationId && debtorIds.Contains(i.SubscriberId) && i.TotalInvoiceAmount > 0L)
            .OrderByDescending(i => i.CreatedAtUtc)
            .Select(i => new { i.SubscriberId, i.TotalInvoiceAmount })
            .ToListAsync(ct);

        var invoicesBySubscriber = invoices
            .GroupBy(i => i.SubscriberId)
            .ToDictionary(g => g.Key, g => g.Select(x => x.TotalInvoiceAmount).ToList());

        var result = new Dictionary<long, int>(debtors.Count);
        foreach (var debtor in debtors)
        {
            if (invoicesBySubscriber.TryGetValue(debtor.Id, out var amounts))
            {
                result[debtor.Id] = CountOverdueFromRecentInvoices(debtor.CachedBalance, amounts);
            }
            else
            {
                result[debtor.Id] = 0;
            }
        }

        return result;
    }

    public Task AddAsync(Invoice invoice, CancellationToken ct = default) =>
        _db.Invoices.AddAsync(invoice, ct).AsTask();

    private static int CountOverdueFromRecentInvoices(long cachedBalance, IReadOnlyList<long> recentInvoiceAmounts)
    {
        long remainingDebt = cachedBalance;
        int unpaidWeeks = 0;

        foreach (long invoiceAmount in recentInvoiceAmounts)
        {
            if (remainingDebt <= 0L)
            {
                break;
            }

            unpaidWeeks++;
            remainingDebt -= invoiceAmount;
        }

        return unpaidWeeks;
    }
}

public sealed class PaymentRepository : IPaymentRepository
{
    private readonly AppDbContext _db;

    public PaymentRepository(AppDbContext db) => _db = db;

    public Task<Payment?> GetByIdAsync(long paymentId, CancellationToken ct = default) =>
        _db.Payments.FirstOrDefaultAsync(p => p.Id == paymentId, ct);

    public Task<Payment?> GetByClientReceiptUuidAsync(Guid clientReceiptUuid, CancellationToken ct = default) =>
        _db.Payments.FirstOrDefaultAsync(p => p.ClientReceiptUuid == clientReceiptUuid, ct);

    public async Task<IReadOnlyList<Payment>> GetUnsettledByEmployeeAsync(
        long stationId,
        long employeeUserId,
        CancellationToken ct = default) =>
        await _db.Payments
            .Where(p =>
                p.StationId == stationId &&
                p.CollectedByUserId == employeeUserId &&
                p.SettlementId == null &&
                (p.Status == PaymentStatus.Active || p.Status == PaymentStatus.PendingCancellation))
            .OrderBy(p => p.CollectedAtUtc)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<Payment>> GetUnsettledByStationAsync(
        long stationId,
        CancellationToken ct = default) =>
        await _db.Payments
            .AsNoTracking()
            .Where(p =>
                p.StationId == stationId &&
                p.SettlementId == null &&
                (p.Status == PaymentStatus.Active || p.Status == PaymentStatus.PendingCancellation))
            .OrderBy(p => p.CollectedAtUtc)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<Payment>> GetPendingCancellationsByStationAsync(
        long stationId,
        CancellationToken ct = default) =>
        await _db.Payments
            .AsNoTracking()
            .Where(p => p.StationId == stationId && p.Status == PaymentStatus.PendingCancellation)
            .OrderBy(p => p.CollectedAtUtc)
            .ToListAsync(ct);

    public Task AddAsync(Payment payment, CancellationToken ct = default) =>
        _db.Payments.AddAsync(payment, ct).AsTask();
}

public sealed class LedgerRepository : ILedgerRepository
{
    private readonly AppDbContext _db;

    public LedgerRepository(AppDbContext db) => _db = db;

    public async Task<(IReadOnlyList<LedgerEntry> Items, int TotalCount)> GetBySubscriberAsync(
        long subscriberId,
        int page,
        int pageSize,
        CancellationToken ct = default)
    {
        var query = _db.LedgerEntries
            .AsNoTracking()
            .Where(l => l.SubscriberId == subscriberId);

        int totalCount = await query.CountAsync(ct);
        var items = await query
            .OrderByDescending(l => l.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(ct);

        return (items, totalCount);
    }

    public Task AddAsync(LedgerEntry entry, CancellationToken ct = default) =>
        _db.LedgerEntries.AddAsync(entry, ct).AsTask();

    public Task AddRangeAsync(IReadOnlyList<LedgerEntry> entries, CancellationToken ct = default) =>
        _db.LedgerEntries.AddRangeAsync(entries, ct);
}

public sealed class CashSettlementRepository : ICashSettlementRepository
{
    private readonly AppDbContext _db;

    public CashSettlementRepository(AppDbContext db) => _db = db;

    public Task AddAsync(CashSettlement settlement, CancellationToken ct = default) =>
        _db.CashSettlements.AddAsync(settlement, ct).AsTask();
}

public sealed class SmsOutboxRepository : ISmsOutboxRepository
{
    private readonly AppDbContext _db;

    public SmsOutboxRepository(AppDbContext db) => _db = db;

    public Task<SmsOutboxMessage?> GetByIdAsync(long messageId, CancellationToken ct = default) =>
        _db.SmsOutbox.FirstOrDefaultAsync(m => m.Id == messageId, ct);

    public Task<bool> ExistsByReferenceKeyAsync(
        long stationId,
        string referenceKey,
        CancellationToken ct = default) =>
        _db.SmsOutbox.AnyAsync(
            m => m.StationId == stationId && m.ReferenceKey == referenceKey,
            ct);

    public async Task<IReadOnlyList<SmsOutboxMessage>> GetClaimableBatchAsync(
        long stationId,
        int maxCount,
        DateTime staleClaimCutoffUtc,
        CancellationToken ct = default) =>
        await _db.SmsOutbox
            .Where(m =>
                m.StationId == stationId &&
                (m.Status == SmsStatus.Pending ||
                 (m.Status == SmsStatus.Claimed &&
                  m.ClaimedAtUtc != null &&
                  m.ClaimedAtUtc <= staleClaimCutoffUtc)))
            .OrderBy(m => m.Priority)
            .ThenBy(m => m.CreatedAtUtc)
            .ThenBy(m => m.Id)
            .Take(maxCount)
            .ToListAsync(ct);

    public async Task<int> ReroutePendingRecipientPhoneAsync(
        long stationId,
        long subscriberId,
        string normalizedNewPhone,
        CancellationToken ct = default)
    {
        var pendingMessages = await _db.SmsOutbox
            .Where(m =>
                m.StationId == stationId &&
                m.SubscriberId == subscriberId &&
                m.Status == SmsStatus.Pending)
            .ToListAsync(ct);

        foreach (var msg in pendingMessages)
        {
            msg.UpdateRecipientPhone(normalizedNewPhone);
        }

        return pendingMessages.Count;
    }

    public async Task<SmsOutboxStats> GetStatsByStationAsync(
        long stationId,
        DateTime startOfUtcDay,
        CancellationToken ct = default)
    {
        var stationQuery = _db.SmsOutbox.AsNoTracking().Where(m => m.StationId == stationId);

        int pending = await stationQuery.CountAsync(m => m.Status == SmsStatus.Pending, ct);
        int claimed = await stationQuery.CountAsync(m => m.Status == SmsStatus.Claimed, ct);
        int failed = await stationQuery.CountAsync(m => m.Status == SmsStatus.Failed, ct);
        int sentToday = await stationQuery.CountAsync(
            m => m.Status == SmsStatus.Sent && m.SentAtUtc != null && m.SentAtUtc >= startOfUtcDay,
            ct);

        return new SmsOutboxStats(pending, claimed, failed, sentToday);
    }

    public async Task<IReadOnlyList<SmsOutboxMessage>> GetRecentByStationAsync(
        long stationId,
        SmsStatus? statusFilter,
        int take,
        CancellationToken ct = default)
    {
        IQueryable<SmsOutboxMessage> query = _db.SmsOutbox
            .AsNoTracking()
            .Where(m => m.StationId == stationId);

        if (statusFilter.HasValue)
        {
            query = query.Where(m => m.Status == statusFilter.Value);
        }

        return await query
            .OrderByDescending(m => m.CreatedAtUtc)
            .ThenByDescending(m => m.Id)
            .Take(take)
            .ToListAsync(ct);
    }

    public async Task<int> ResetFailedToPendingAsync(long stationId, CancellationToken ct = default)
    {
        var failedMessages = await _db.SmsOutbox
            .Where(m => m.StationId == stationId && m.Status == SmsStatus.Failed)
            .ToListAsync(ct);

        foreach (var msg in failedMessages)
        {
            msg.ResetToPending();
        }

        return failedMessages.Count;
    }

    public Task AddAsync(SmsOutboxMessage message, CancellationToken ct = default) =>
        _db.SmsOutbox.AddAsync(message, ct).AsTask();
}
