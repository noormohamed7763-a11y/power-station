using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class SubscriberLedgerTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 10, 0, 0, DateTimeKind.Utc);

    private static Subscriber CreateActiveSubscriber() =>
        Subscriber.Create(
            stationId: 1,
            zoneId: 2,
            subscriptionPlanId: 1,
            routeSequence: 10,
            fullName: "أحمد علي محمد",
            normalizedName: "احمد علي محمد",
            phone: "777123456",
            meterNumber: "M-1001",
            initialMeterReading: 120.5m,
            createdAtUtc: NowUtc);

    [Fact]
    public void ApplyLedgerMovement_ShouldAccumulateExactYemeniRial_AcrossInvoicesPartialPaymentsExtraFeesAndOverpayments()
    {
        var subscriber = CreateActiveSubscriber();

        // 1. Weekly invoice with exact non-rounded Yemeni Rial amount: 14,327 YER
        var invoiceEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.WeeklyInvoiceDebit,
            amount: 14_327L,
            referenceId: 101,
            createdByUserId: 3,
            description: "فاتورة الأسبوع الأول",
            createdAtUtc: NowUtc.AddMinutes(1));

        subscriber.CachedBalance.Should().Be(14_327L);
        invoiceEntry.Amount.Should().Be(14_327L);
        invoiceEntry.BalanceAfter.Should().Be(14_327L);

        // 2. Partial payment: -5,000 YER -> remaining debt 9,327 YER
        var partialPaymentEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.PaymentCredit,
            amount: -5_000L,
            referenceId: 201,
            createdByUserId: 3,
            description: "سداد جزئي نقداً",
            createdAtUtc: NowUtc.AddMinutes(2));

        subscriber.CachedBalance.Should().Be(9_327L);
        partialPaymentEntry.BalanceAfter.Should().Be(9_327L);

        // 3. Extra reconnection fee: +2,500 YER -> debt 11,827 YER
        var extraFeeEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.ExtraFeeDebit,
            amount: 2_500L,
            referenceId: null,
            createdByUserId: 1,
            description: "رسوم إعادة توصيل",
            createdAtUtc: NowUtc.AddMinutes(3));

        subscriber.CachedBalance.Should().Be(11_827L);
        extraFeeEntry.EntryType.Should().Be(LedgerEntryType.ExtraFeeDebit);
        extraFeeEntry.BalanceAfter.Should().Be(11_827L);

        // 4. Overpayment: -15,000 YER -> credit balance -3,173 YER (رصيد له)
        var overpaymentEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.PaymentCredit,
            amount: -15_000L,
            referenceId: 202,
            createdByUserId: 3,
            description: "سداد مع رصيد مقدم",
            createdAtUtc: NowUtc.AddMinutes(4));

        subscriber.CachedBalance.Should().Be(-3_173L);
        overpaymentEntry.BalanceAfter.Should().Be(-3_173L);

        // 5. Next week invoice automatically consumes credit balance: +4,173 YER -> 1,000 YER
        var nextInvoiceEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.WeeklyInvoiceDebit,
            amount: 4_173L,
            referenceId: 102,
            createdByUserId: 3,
            description: "فاتورة الأسبوع الثاني",
            createdAtUtc: NowUtc.AddDays(7));

        subscriber.CachedBalance.Should().Be(1_000L);
        nextInvoiceEntry.BalanceAfter.Should().Be(1_000L);
    }

    [Fact]
    public void ApplyLedgerMovement_ShouldSupportPaymentReversalAndReadingAdjustments()
    {
        var subscriber = CreateActiveSubscriber();

        subscriber.ApplyLedgerMovement(
            LedgerEntryType.OpeningBalance,
            amount: 8_000L,
            referenceId: null,
            createdByUserId: 1,
            description: "رصيد افتتاحي",
            createdAtUtc: NowUtc);

        subscriber.ApplyLedgerMovement(
            LedgerEntryType.PaymentCredit,
            amount: -3_000L,
            referenceId: 500,
            createdByUserId: 2,
            description: "سند قبض",
            createdAtUtc: NowUtc.AddMinutes(1));

        // Admin approves payment cancellation -> reversal debit restores debt
        var reversal = subscriber.ApplyLedgerMovement(
            LedgerEntryType.PaymentReversalDebit,
            amount: 3_000L,
            referenceId: 500,
            createdByUserId: 1,
            description: "عكس سند ملغى",
            createdAtUtc: NowUtc.AddMinutes(2));

        subscriber.CachedBalance.Should().Be(8_000L);
        reversal.BalanceAfter.Should().Be(8_000L);

        // Negative reading adjustment reduces debt
        var adjustment = subscriber.ApplyLedgerMovement(
            LedgerEntryType.ReadingAdjustment,
            amount: -450L,
            referenceId: 77,
            createdByUserId: 1,
            description: "تسوية خطأ قراءة",
            createdAtUtc: NowUtc.AddMinutes(3));

        subscriber.CachedBalance.Should().Be(7_550L);
        adjustment.BalanceAfter.Should().Be(7_550L);
    }

    [Theory]
    [InlineData(LedgerEntryType.WeeklyInvoiceDebit, 0L)]
    [InlineData(LedgerEntryType.WeeklyInvoiceDebit, -100L)]
    [InlineData(LedgerEntryType.ExtraFeeDebit, -50L)]
    [InlineData(LedgerEntryType.PaymentReversalDebit, 0L)]
    [InlineData(LedgerEntryType.PaymentCredit, 0L)]
    [InlineData(LedgerEntryType.PaymentCredit, 500L)]
    [InlineData(LedgerEntryType.OpeningBalance, 0L)]
    [InlineData(LedgerEntryType.ReadingAdjustment, 0L)]
    public void ApplyLedgerMovement_ShouldRejectInvalidSignForEntryType(LedgerEntryType entryType, long invalidAmount)
    {
        var subscriber = CreateActiveSubscriber();

        var act = () => subscriber.ApplyLedgerMovement(
            entryType,
            invalidAmount,
            referenceId: null,
            createdByUserId: 1,
            description: "حركة غير صالحة",
            createdAtUtc: NowUtc);

        act.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.InvalidLedgerEntrySign);
    }

    [Fact]
    public void UpdateLastMeterReading_ShouldRejectReadingLowerThanPrevious()
    {
        var subscriber = CreateActiveSubscriber();

        var act = () => subscriber.UpdateLastMeterReading(120.4m, NowUtc.AddDays(1));

        act.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.ReadingLowerThanPrevious);
    }
}
