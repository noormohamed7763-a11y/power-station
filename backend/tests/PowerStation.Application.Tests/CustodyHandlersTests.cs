using FluentAssertions;
using NSubstitute;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Custody;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class CustodyHandlersTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 14, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task CancellationWorkflow_EmployeeRequestKeepsCustody_AdminApprovalReversesLedgerAndRemovesCustody()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var clock = Substitute.For<IDateTimeProvider>();
        var paymentRepo = Substitute.For<IPaymentRepository>();
        var subscriberRepo = Substitute.For<ISubscriberRepository>();
        var ledgerRepo = Substitute.For<ILedgerRepository>();
        var uow = Substitute.For<IUnitOfWork>();

        clock.UtcNow.Returns(NowUtc);
        tenant.StationId.Returns(1L);

        var subscriber = Subscriber.Create(1L, 1L, 1L, 1, "خالد", "خالد", "777111222", "M-1", 50m, NowUtc.AddDays(-5)).WithId(10L);
        subscriber.ApplyLedgerMovement(LedgerEntryType.WeeklyInvoiceDebit, 10_000L, 1L, 3L, "فاتورة", NowUtc.AddDays(-2));
        subscriber.ApplyLedgerMovement(LedgerEntryType.PaymentCredit, -6_000L, 50L, 3L, "سداد", NowUtc.AddHours(-1));
        subscriber.CachedBalance.Should().Be(4_000L);

        var payment = Payment.Create(Guid.NewGuid(), "U3-A1-00050", 1L, 10L, 3L, "DEV-1", 6_000L, 1, NowUtc.AddHours(-1), NowUtc).WithId(50L);
        paymentRepo.GetByIdAsync(50L, Arg.Any<CancellationToken>()).Returns(payment);
        subscriberRepo.GetByIdAsync(10L, Arg.Any<CancellationToken>()).Returns(subscriber);

        // 1. Employee requests cancellation -> PendingCancellation, still in custody
        tenant.UserId.Returns(3L);
        tenant.Role.Returns(UserRole.Employee);
        var requestHandler = new RequestPaymentCancellationHandler(tenant, paymentRepo, uow);
        var reqResult = await requestHandler.HandleAsync(new RequestPaymentCancellationCommand(50L, "خطأ في المبلغ"));

        reqResult.IsSuccess.Should().BeTrue();
        payment.Status.Should().Be(PaymentStatus.PendingCancellation);
        payment.CountsTowardCustody.Should().BeTrue();

        // 2. Employee cannot approve cancellation
        var approveHandler = new ApprovePaymentCancellationHandler(tenant, clock, paymentRepo, subscriberRepo, ledgerRepo, uow);
        var empApprove = await approveHandler.HandleAsync(new ApprovePaymentCancellationCommand(50L));
        empApprove.IsFailure.Should().BeTrue();
        empApprove.Error!.Code.Should().Be(ApplicationErrorCodes.Forbidden);

        // 3. Admin approves cancellation -> Cancelled, removed from custody, ledger reversed back to 10,000
        tenant.UserId.Returns(1L);
        tenant.Role.Returns(UserRole.Admin);
        var adminApprove = await approveHandler.HandleAsync(new ApprovePaymentCancellationCommand(50L));

        adminApprove.IsSuccess.Should().BeTrue();
        payment.Status.Should().Be(PaymentStatus.Cancelled);
        payment.CountsTowardCustody.Should().BeFalse();
        subscriber.CachedBalance.Should().Be(10_000L);
        await ledgerRepo.Received(1).AddAsync(
            Arg.Is<LedgerEntry>(e => e.EntryType == LedgerEntryType.PaymentReversalDebit && e.Amount == 6_000L),
            Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task SettleEmployeeCustody_ShouldLockActivePaymentsAndZeroActiveCustodyWhileExcludingPending()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var clock = Substitute.For<IDateTimeProvider>();
        var userRepo = Substitute.For<IUserRepository>();
        var paymentRepo = Substitute.For<IPaymentRepository>();
        var settlementRepo = Substitute.For<ICashSettlementRepository>();
        var uow = Substitute.For<IUnitOfWork>();

        tenant.StationId.Returns(1L);
        tenant.UserId.Returns(1L);
        tenant.Role.Returns(UserRole.Admin);
        clock.UtcNow.Returns(NowUtc);

        var employee = User.Create(1L, "محصل ميداني", "771234567", "hash", UserRole.Employee, NowUtc.AddMonths(-1)).WithId(3L);
        userRepo.GetByIdAsync(3L, Arg.Any<CancellationToken>()).Returns(employee);

        var p1 = Payment.Create(Guid.NewGuid(), "U3-A1-001", 1L, 10L, 3L, "D1", 10_000L, 1, NowUtc, NowUtc).WithId(1L);
        var p2 = Payment.Create(Guid.NewGuid(), "U3-A1-002", 1L, 11L, 3L, "D1", 7_500L, 1, NowUtc, NowUtc).WithId(2L);
        var pPending = Payment.Create(Guid.NewGuid(), "U3-A1-003", 1L, 12L, 3L, "D1", 4_000L, 1, NowUtc, NowUtc).WithId(3L);
        pPending.RequestCancellation(3L, "بانتظار مراجعة المدير");

        paymentRepo.GetUnsettledByEmployeeAsync(1L, 3L, Arg.Any<CancellationToken>())
            .Returns([p1, p2, pPending]);

        settlementRepo.AddAsync(Arg.Any<CashSettlement>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                ci.Arg<CashSettlement>().WithId(77L);
                return Task.CompletedTask;
            });

        var handler = new SettleEmployeeCustodyHandler(tenant, clock, userRepo, paymentRepo, settlementRepo, uow);
        var result = await handler.HandleAsync(new SettleEmployeeCustodyCommand(3L, "تصفية نهاية اليوم"));

        result.IsSuccess.Should().BeTrue();
        result.Value!.SettlementId.Should().Be(77L);
        result.Value!.TotalCollectedAmount.Should().Be(17_500L);
        result.Value!.ReceiptsCount.Should().Be(2);

        p1.IsSettled.Should().BeTrue();
        p1.CountsTowardCustody.Should().BeFalse();
        p2.IsSettled.Should().BeTrue();
        p2.CountsTowardCustody.Should().BeFalse();

        // Pending cancellation payment remains unsettled and in custody until Admin resolves it
        pPending.IsSettled.Should().BeFalse();
        pPending.CountsTowardCustody.Should().BeTrue();
    }
}
