using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class PaymentStateMachineTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 10, 0, 0, DateTimeKind.Utc);

    private static Payment CreateActivePayment(long amount = 12_500L) =>
        Payment.Create(
            clientReceiptUuid: Guid.NewGuid(),
            localReceiptCode: "U3-A9-00142",
            stationId: 1,
            subscriberId: 10,
            collectedByUserId: 3,
            deviceId: "ANDROID-DEV-01",
            amountPaid: amount,
            initialPrintCount: 1,
            collectedAtUtc: NowUtc,
            syncedAtUtc: NowUtc.AddMinutes(5));

    [Fact]
    public void PrintCount_ShouldDistinguishOriginalFromCopyPrints()
    {
        var payment = CreateActivePayment();

        payment.PrintCount.Should().Be(1);
        payment.IsOriginalPrint.Should().BeTrue();

        int secondPrint = payment.RecordPrint();
        secondPrint.Should().Be(2);
        payment.IsOriginalPrint.Should().BeFalse();

        int thirdPrint = payment.RecordPrint();
        thirdPrint.Should().Be(3);
        payment.IsOriginalPrint.Should().BeFalse();
    }

    [Fact]
    public void EmployeeCanRequestCancellation_ButAmountRemainsInCustodyAndEmployeeCannotFinalizeIt()
    {
        var payment = CreateActivePayment();

        payment.RequestCancellation(requestedByUserId: 3, reason: "خطأ في إدخال المبلغ");

        payment.Status.Should().Be(PaymentStatus.PendingCancellation);
        payment.CancellationRequestedByUserId.Should().Be(3);
        payment.CancellationReason.Should().Be("خطأ في إدخال المبلغ");
        payment.CountsTowardCustody.Should().BeTrue();

        var employeeApproveAct = () => payment.ApproveCancellation(
            approvedByUserId: 3,
            approverRole: UserRole.Employee,
            cancelledAtUtc: NowUtc.AddMinutes(10));

        employeeApproveAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.AdminApprovalRequired);

        payment.Status.Should().Be(PaymentStatus.PendingCancellation);
    }

    [Fact]
    public void AdminCanApproveCancellation_WhichRemovesPaymentFromCustody()
    {
        var payment = CreateActivePayment();
        payment.RequestCancellation(requestedByUserId: 3, reason: "سند مكرر");

        var cancelledAt = NowUtc.AddMinutes(15);
        payment.ApproveCancellation(approvedByUserId: 1, approverRole: UserRole.Admin, cancelledAtUtc: cancelledAt);

        payment.Status.Should().Be(PaymentStatus.Cancelled);
        payment.CancellationApprovedByAdminId.Should().Be(1);
        payment.CancelledAtUtc.Should().Be(cancelledAt);
        payment.CountsTowardCustody.Should().BeFalse();
    }

    [Fact]
    public void AdminCanRejectCancellation_WhichRestoresActiveStatus()
    {
        var payment = CreateActivePayment();
        payment.RequestCancellation(requestedByUserId: 3, reason: "طلب بالخطأ");

        payment.RejectCancellation(UserRole.Admin);

        payment.Status.Should().Be(PaymentStatus.Active);
        payment.CancellationRequestedByUserId.Should().BeNull();
        payment.CancellationReason.Should().BeNull();
        payment.CountsTowardCustody.Should().BeTrue();
    }

    [Fact]
    public void RequestCancellation_ShouldRequireNonEmptyReason()
    {
        var payment = CreateActivePayment();

        var act = () => payment.RequestCancellation(requestedByUserId: 3, reason: "   ");

        act.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.CancellationReasonRequired);
    }

    [Fact]
    public void SettledPayment_CannotBeCancelledOrSettledAgain()
    {
        var payment = CreateActivePayment();
        payment.AssignToSettlement(settlementId: 99);

        payment.IsSettled.Should().BeTrue();
        payment.SettlementId.Should().Be(99);
        payment.CountsTowardCustody.Should().BeFalse();

        var cancelAct = () => payment.RequestCancellation(requestedByUserId: 1, reason: "محاولة إلغاء بعد التصفية");
        cancelAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.PaymentAlreadySettled);

        var settleAgainAct = () => payment.AssignToSettlement(settlementId: 100);
        settleAgainAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.PaymentAlreadySettled);
    }

    [Fact]
    public void PendingCancellationPayment_CannotBeAssignedToSettlement()
    {
        var payment = CreateActivePayment();
        payment.RequestCancellation(requestedByUserId: 3, reason: "بانتظار مراجعة المدير");

        var settleAct = () => payment.AssignToSettlement(settlementId: 50);

        settleAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.PaymentNotActive);
    }
}
