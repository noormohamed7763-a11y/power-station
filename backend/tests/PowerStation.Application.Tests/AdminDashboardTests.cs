using FluentAssertions;
using NSubstitute;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Admin;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class AdminDashboardTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 15, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task GetAdminDashboard_ShouldEnforceDualDisconnectionCriteriaAndAggregateCustody()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var stationRepo = Substitute.For<IStationRepository>();
        var userRepo = Substitute.For<IUserRepository>();
        var paymentRepo = Substitute.For<IPaymentRepository>();
        var subscriberRepo = Substitute.For<ISubscriberRepository>();
        var invoiceRepo = Substitute.For<IInvoiceRepository>();
        var readingRepo = Substitute.For<IMeterReadingRepository>();
        var phoneHistoryRepo = Substitute.For<ISubscriberPhoneHistoryRepository>();
        var meterReplacementRepo = Substitute.For<IMeterReplacementRepository>();

        readingRepo.GetRecentAnomaliesByStationAsync(1L, Arg.Any<int>(), Arg.Any<CancellationToken>()).Returns([]);
        phoneHistoryRepo.GetRecentByStationAsync(1L, Arg.Any<int>(), Arg.Any<CancellationToken>()).Returns([]);
        meterReplacementRepo.GetRecentByStationAsync(1L, Arg.Any<int>(), Arg.Any<CancellationToken>()).Returns([]);

        tenant.StationId.Returns(1L);
        tenant.UserId.Returns(1L);
        tenant.Role.Returns(UserRole.Admin);

        var station = Station.Create(
            "محطة النور", "777000111", "صنعاء", 450L, 500L, 1_500L,
            disconnectionThreshold: 30_000L,
            maxOverdueWeeks: 3,
            maxOfflineCashLimit: null,
            maxOfflineHoursLimit: null,
            licenseExpiresAtUtc: NowUtc.AddDays(30),
            createdAtUtc: NowUtc.AddMonths(-1)).WithId(1L);

        var emp = User.Create(1L, "محمد المحصل", "771234567", "hash", UserRole.Employee, NowUtc.AddMonths(-1)).WithId(3L);
        emp.RecordSync(NowUtc.AddMinutes(-15));

        var pActive = Payment.Create(Guid.NewGuid(), "U3-A1-01", 1L, 10L, 3L, "D1", 12_000L, 1, NowUtc, NowUtc).WithId(1L);
        var pPending = Payment.Create(Guid.NewGuid(), "U3-A1-02", 1L, 11L, 3L, "D1", 3_000L, 1, NowUtc, NowUtc).WithId(2L);
        pPending.RequestCancellation(3L, "مراجعة");

        // Sub 1: Exceeds debt threshold (35,000 >= 30,000), only 1 week overdue -> DISCONNECT
        var subDebt = Subscriber.Create(1L, 1L, 1L, 1, "مديون مبلغ", "مديون مبلغ", "771000001", "M-1", 10m, NowUtc).WithId(10L);
        subDebt.ApplyLedgerMovement(LedgerEntryType.OpeningBalance, 35_000L, null, 1L, "رصيد", NowUtc);

        // Sub 2: Low debt (8,000 < 30,000), but 3 weeks overdue -> DISCONNECT
        var subWeeks = Subscriber.Create(1L, 1L, 1L, 2, "متأخر أسابيع", "متاخر اسابيع", "771000002", "M-2", 10m, NowUtc).WithId(11L);
        subWeeks.ApplyLedgerMovement(LedgerEntryType.OpeningBalance, 8_000L, null, 1L, "رصيد", NowUtc);

        // Sub 3: Below both thresholds -> DO NOT DISCONNECT
        var subOk = Subscriber.Create(1L, 1L, 1L, 3, "منتظم", "منتظم", "771000003", "M-3", 10m, NowUtc).WithId(12L);
        subOk.ApplyLedgerMovement(LedgerEntryType.OpeningBalance, 10_000L, null, 1L, "رصيد", NowUtc);

        // Sub 4: Already disconnected -> EXCLUDE
        var subDisconnected = Subscriber.Create(1L, 1L, 1L, 4, "مفصول مسبقاً", "مفصول مسبقا", "771000004", "M-4", 10m, NowUtc).WithId(13L);
        subDisconnected.ApplyLedgerMovement(LedgerEntryType.OpeningBalance, 50_000L, null, 1L, "رصيد", NowUtc);
        subDisconnected.ChangeServiceStatus(ServiceStatus.Disconnected, NowUtc);

        stationRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(station);
        userRepo.GetAllByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([emp]);
        paymentRepo.GetUnsettledByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([pActive, pPending]);
        paymentRepo.GetPendingCancellationsByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([pPending]);
        subscriberRepo.GetAllByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([subDebt, subWeeks, subOk, subDisconnected]);
        invoiceRepo.GetUnpaidOverdueWeeksByStationAsync(1L, Arg.Any<CancellationToken>())
            .Returns(new Dictionary<long, int> { [10L] = 1, [11L] = 3, [12L] = 2, [13L] = 5 });

        var handler = new GetAdminDashboardHandler(
            tenant, stationRepo, userRepo, paymentRepo, subscriberRepo, invoiceRepo,
            readingRepo, phoneHistoryRepo, meterReplacementRepo);
        var result = await handler.HandleAsync();

        result.IsSuccess.Should().BeTrue();
        var dashboard = result.Value!;

        dashboard.TotalUnsettledCustodyAmount.Should().Be(15_000L);
        dashboard.EmployeeCustodies.Should().ContainSingle();
        dashboard.EmployeeCustodies[0].PendingCancellationsCount.Should().Be(1);
        dashboard.EmployeeCustodies[0].LastSyncAtUtc.Should().Be(NowUtc.AddMinutes(-15));

        dashboard.DisconnectionList.Should().HaveCount(2);
        dashboard.DisconnectionList.Should().Contain(d => d.SubscriberId == 10L && d.ExceedsDebtThreshold && !d.ExceedsOverdueWeeks);
        dashboard.DisconnectionList.Should().Contain(d => d.SubscriberId == 11L && !d.ExceedsDebtThreshold && d.ExceedsOverdueWeeks);
    }

    [Fact]
    public async Task GetAdminDashboard_WhenCalledByEmployee_ShouldReturnForbidden()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        tenant.Role.Returns(UserRole.Employee);

        var handler = new GetAdminDashboardHandler(
            tenant,
            Substitute.For<IStationRepository>(),
            Substitute.For<IUserRepository>(),
            Substitute.For<IPaymentRepository>(),
            Substitute.For<ISubscriberRepository>(),
            Substitute.For<IInvoiceRepository>(),
            Substitute.For<IMeterReadingRepository>(),
            Substitute.For<ISubscriberPhoneHistoryRepository>(),
            Substitute.For<IMeterReplacementRepository>());

        var result = await handler.HandleAsync();

        result.IsFailure.Should().BeTrue();
        result.Error!.Code.Should().Be(ApplicationErrorCodes.Forbidden);
    }
}
