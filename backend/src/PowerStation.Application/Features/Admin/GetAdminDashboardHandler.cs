using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Admin;

public sealed class GetAdminDashboardHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IStationRepository _stationRepository;
    private readonly IUserRepository _userRepository;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IInvoiceRepository _invoiceRepository;

    public GetAdminDashboardHandler(
        ICurrentTenantProvider tenantProvider,
        IStationRepository stationRepository,
        IUserRepository userRepository,
        IPaymentRepository paymentRepository,
        ISubscriberRepository subscriberRepository,
        IInvoiceRepository invoiceRepository)
    {
        _tenantProvider = tenantProvider;
        _stationRepository = stationRepository;
        _userRepository = userRepository;
        _paymentRepository = paymentRepository;
        _subscriberRepository = subscriberRepository;
        _invoiceRepository = invoiceRepository;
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

        return Result<AdminDashboardDto>.Success(new AdminDashboardDto(
            totalUnsettledCustody,
            employeeSummaries,
            pendingDtos,
            disconnectionList));
    }
}
