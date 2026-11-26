using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Sms;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Admin;

public sealed class GetAdminDashboardHandler
{
    private const int RecentAlertsLimit = 25;

    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IStationRepository _stationRepository;
    private readonly IUserRepository _userRepository;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IInvoiceRepository _invoiceRepository;
    private readonly IMeterReadingRepository _meterReadingRepository;
    private readonly ISubscriberPhoneHistoryRepository _phoneHistoryRepository;
    private readonly IMeterReplacementRepository _meterReplacementRepository;
    private readonly ISmsOutboxRepository? _smsOutboxRepository;
    private readonly IDateTimeProvider? _dateTimeProvider;

    public GetAdminDashboardHandler(
        ICurrentTenantProvider tenantProvider,
        IStationRepository stationRepository,
        IUserRepository userRepository,
        IPaymentRepository paymentRepository,
        ISubscriberRepository subscriberRepository,
        IInvoiceRepository invoiceRepository,
        IMeterReadingRepository meterReadingRepository,
        ISubscriberPhoneHistoryRepository phoneHistoryRepository,
        IMeterReplacementRepository meterReplacementRepository,
        ISmsOutboxRepository? smsOutboxRepository = null,
        IDateTimeProvider? dateTimeProvider = null)
    {
        _tenantProvider = tenantProvider;
        _stationRepository = stationRepository;
        _userRepository = userRepository;
        _paymentRepository = paymentRepository;
        _subscriberRepository = subscriberRepository;
        _invoiceRepository = invoiceRepository;
        _meterReadingRepository = meterReadingRepository;
        _phoneHistoryRepository = phoneHistoryRepository;
        _meterReplacementRepository = meterReplacementRepository;
        _smsOutboxRepository = smsOutboxRepository;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task<Result<AdminDashboardDto>> HandleAsync(CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<AdminDashboardDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "لوحة تحكم المدير متاحة للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<AdminDashboardDto>.Failure(ApplicationErrorCodes.NotFound, "المحطة غير موجودة.");
        }

        var users = await _userRepository.GetAllByStationAsync(station.Id, ct);
        var unsettledPayments = await _paymentRepository.GetUnsettledByStationAsync(station.Id, ct);
        var pendingCancellations = await _paymentRepository.GetPendingCancellationsByStationAsync(station.Id, ct);
        var subscribers = await _subscriberRepository.GetAllByStationAsync(station.Id, ct);
        var overdueWeeksMap = await _invoiceRepository.GetUnpaidOverdueWeeksByStationAsync(station.Id, ct);

        var recentAnomalies = await _meterReadingRepository.GetRecentAnomaliesByStationAsync(station.Id, RecentAlertsLimit, ct);
        var recentPhoneChanges = await _phoneHistoryRepository.GetRecentByStationAsync(station.Id, RecentAlertsLimit, ct);
        var recentMeterReplacements = await _meterReplacementRepository.GetRecentByStationAsync(station.Id, RecentAlertsLimit, ct);

        var userMap = new Dictionary<long, User>(users.Count);
        foreach (var u in users)
        {
            userMap[u.Id] = u;
        }

        var subscriberMap = new Dictionary<long, Subscriber>(subscribers.Count);
        foreach (var s in subscribers)
        {
            subscriberMap[s.Id] = s;
        }

        var custodyByUser = unsettledPayments
            .Where(p => p.CountsTowardCustody)
            .GroupBy(p => p.CollectedByUserId)
            .ToDictionary(g => g.Key, g => g.ToList());

        var employeeSummaries = users
            .Where(u => u.Role == UserRole.Employee)
            .Select(u =>
            {
                custodyByUser.TryGetValue(u.Id, out var userPayments);
                long custodyAmount = userPayments?.Sum(p => p.AmountPaid) ?? 0L;
                int receiptsCount = userPayments?.Count ?? 0;
                int pendingCount = userPayments?.Count(p => p.Status == PaymentStatus.PendingCancellation) ?? 0;

                return new EmployeeCustodySummaryDto(
                    u.Id,
                    u.FullName,
                    u.Phone,
                    u.IsActive,
                    u.LastSyncAt,
                    custodyAmount,
                    receiptsCount,
                    pendingCount);
            })
            .ToList();

        long totalUnsettledCustody = employeeSummaries.Sum(e => e.UnsettledCustodyAmount);

        var pendingDtos = pendingCancellations
            .Select(p => new PendingCancellationDto(
                p.Id,
                p.LocalReceiptCode,
                p.SubscriberId,
                p.CollectedByUserId,
                p.AmountPaid,
                p.CancellationReason,
                p.CollectedAtUtc))
            .ToList();

        var disconnectionList = new List<DisconnectionCandidateDto>();
        foreach (var sub in subscribers)
        {
            int overdueWeeks = overdueWeeksMap.GetValueOrDefault(sub.Id, 0);
            if (!station.ShouldDisconnect(sub.CachedBalance, overdueWeeks, sub.ServiceStatus))
            {
                continue;
            }

            bool exceedsDebt = station.DisconnectionThreshold > 0 && sub.CachedBalance >= station.DisconnectionThreshold;
            bool exceedsWeeks = station.MaxOverdueWeeks > 0 && overdueWeeks >= station.MaxOverdueWeeks;

            disconnectionList.Add(new DisconnectionCandidateDto(
                sub.Id,
                sub.FullName,
                sub.Phone,
                sub.MeterNumber,
                sub.CachedBalance,
                overdueWeeks,
                exceedsDebt,
                exceedsWeeks));
        }

        var anomalyAlerts = new List<ReadingAnomalyAlertDto>(recentAnomalies.Count);
        foreach (var r in recentAnomalies)
        {
            subscriberMap.TryGetValue(r.SubscriberId, out var sub);
            userMap.TryGetValue(r.ReadByUserId, out var emp);
            anomalyAlerts.Add(new ReadingAnomalyAlertDto(
                r.Id,
                r.SubscriberId,
                sub?.FullName ?? string.Empty,
                sub?.MeterNumber ?? string.Empty,
                r.ReadByUserId,
                emp?.FullName ?? string.Empty,
                r.PreviousReading,
                r.CurrentReading,
                r.Consumption,
                r.AnomalyType,
                r.AnomalyNotes,
                r.ReadAtUtc));
        }

        var phoneAlerts = new List<PhoneChangeAlertDto>(recentPhoneChanges.Count);
        foreach (var p in recentPhoneChanges)
        {
            subscriberMap.TryGetValue(p.SubscriberId, out var sub);
            userMap.TryGetValue(p.ChangedByUserId, out var emp);
            phoneAlerts.Add(new PhoneChangeAlertDto(
                p.Id,
                p.SubscriberId,
                sub?.FullName ?? string.Empty,
                sub?.MeterNumber ?? string.Empty,
                p.OldPhone,
                p.NewPhone,
                p.ChangedByUserId,
                emp?.FullName ?? string.Empty,
                p.Reason,
                p.ChangedAtUtc));
        }

        var replacementAlerts = new List<MeterReplacementAlertDto>(recentMeterReplacements.Count);
        foreach (var m in recentMeterReplacements)
        {
            subscriberMap.TryGetValue(m.SubscriberId, out var sub);
            userMap.TryGetValue(m.ReplacedByUserId, out var emp);
            replacementAlerts.Add(new MeterReplacementAlertDto(
                m.Id,
                m.SubscriberId,
                sub?.FullName ?? string.Empty,
                m.OldMeterNumber,
                m.NewMeterNumber,
                m.ReplacementType,
                m.OldMeterFinalReading,
                m.NewMeterInitialReading,
                m.ReplacedByUserId,
                emp?.FullName ?? string.Empty,
                m.Reason,
                m.ReplacedAtUtc));
        }

        var fieldAlerts = new FieldAlertsDto(anomalyAlerts, phoneAlerts, replacementAlerts);

        DateTime now = _dateTimeProvider?.UtcNow ?? DateTime.UtcNow;

        SmsOutboxStats smsStats = default;
        if (_smsOutboxRepository is not null)
        {
            smsStats = await _smsOutboxRepository.GetStatsByStationAsync(station.Id, now.Date, ct);
        }

        var smsStatus = ManageSmsOutboxHandler.BuildSummary(station, smsStats);
        var licenseSummary = LicenseSummaryBuilder.Build(station, now);

        return Result<AdminDashboardDto>.Success(new AdminDashboardDto(
            totalUnsettledCustody,
            employeeSummaries,
            pendingDtos,
            disconnectionList,
            fieldAlerts,
            smsStatus,
            licenseSummary));
    }
}
