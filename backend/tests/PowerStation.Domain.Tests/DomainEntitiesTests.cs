using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class DomainEntitiesTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 10, 0, 0, DateTimeKind.Utc);

    [Fact]
    public void SubscriptionPlans_ShouldCreateAllFourMvpPlanTypes()
    {
        var standard = SubscriptionPlan.CreateStandardUnified(1, "التعرفة الموحدة", weeklyFixedFee: 500L, minimumCharge: 1_500L);
        var flat = SubscriptionPlan.CreateFixedFlatRate(1, "مقطوعية 2 أمبير", fixedWeeklyAmount: 5_000L);
        var custom = SubscriptionPlan.CreateCustomKwhRate(1, "سعر الورش", customKwhPrice: 400L, weeklyFixedFee: 1_000L);
        var exempt = SubscriptionPlan.CreateExemptOrSubsidized(1, "المساجد والجمعيات", discountAmount: 10_000L);

        standard.PlanType.Should().Be(SubscriptionPlanType.StandardUnifiedKwh);
        standard.IsDefault.Should().BeTrue();

        flat.PlanType.Should().Be(SubscriptionPlanType.FixedFlatRate);
        flat.FixedWeeklyAmount.Should().Be(5_000L);

        custom.PlanType.Should().Be(SubscriptionPlanType.CustomKwhRate);
        custom.CustomKwhPrice.Should().Be(400L);

        exempt.PlanType.Should().Be(SubscriptionPlanType.ExemptOrSubsidized);
        exempt.DiscountAmount.Should().Be(10_000L);
    }

    [Fact]
    public void BillingCycle_ShouldLockPriceAndPreventDoubleClosing()
    {
        var cycle = BillingCycle.Open(1, "الأسبوع 47 - 2026", lockedKwhPrice: 475L, startedAtUtc: NowUtc);

        cycle.LockedKwhPrice.Should().Be(475L);
        cycle.IsClosed.Should().BeFalse();

        cycle.Close(NowUtc.AddDays(7));
        cycle.IsClosed.Should().BeTrue();
        cycle.ClosedAt.Should().Be(NowUtc.AddDays(7));

        var doubleCloseAct = () => cycle.Close(NowUtc.AddDays(8));
        doubleCloseAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.BillingCycleAlreadyClosed);
    }

    [Fact]
    public void User_ShouldSupportKillSwitchAndSyncTracking()
    {
        var user = User.Create(1, "سالم الحبيشي", "771234567", "bcrypt_hash_value", UserRole.Employee, NowUtc);

        user.IsActive.Should().BeTrue();
        user.LastSyncAt.Should().BeNull();

        user.RecordSync(NowUtc.AddHours(2));
        user.LastSyncAt.Should().Be(NowUtc.AddHours(2));

        user.Deactivate();
        user.IsActive.Should().BeFalse();
    }

    [Fact]
    public void CashSettlement_ShouldRequireAdminRoleAndPositiveTotals()
    {
        var employeeAct = () => CashSettlement.Create(
            stationId: 1,
            employeeUserId: 3,
            approvedByAdminId: 3,
            approverRole: UserRole.Employee,
            totalCollectedAmount: 50_000L,
            receiptsCount: 5,
            notes: null,
            settledAtUtc: NowUtc);

        employeeAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.AdminApprovalRequired);

        var settlement = CashSettlement.Create(
            stationId: 1,
            employeeUserId: 3,
            approvedByAdminId: 1,
            approverRole: UserRole.Admin,
            totalCollectedAmount: 50_000L,
            receiptsCount: 5,
            notes: "تصفية عهدة يوم الثلاثاء",
            settledAtUtc: NowUtc);

        settlement.TotalCollectedAmount.Should().Be(50_000L);
        settlement.ReceiptsCount.Should().Be(5);
    }

    [Fact]
    public void Invoice_ShouldStoreExactUnroundedAmountsAndSnapshotPrice()
    {
        var invoice = Invoice.Create(
            stationId: 1,
            subscriberId: 10,
            meterReadingId: 55,
            billingCycleId: 3,
            appliedUnitPrice: 437L,
            consumptionAmount: 13_547L,
            fixedFees: 500L,
            totalInvoiceAmount: 14_047L,
            createdAtUtc: NowUtc);

        invoice.AppliedUnitPrice.Should().Be(437L);
        invoice.TotalInvoiceAmount.Should().Be(14_047L);
    }

    [Fact]
    public void Zone_ShouldSupportRouteOrdering()
    {
        var zone = Zone.Create(1, "حارة النصر", sortOrder: 1);
        zone.ChangeSortOrder(2);

        zone.Name.Should().Be("حارة النصر");
        zone.SortOrder.Should().Be(2);
    }
}
