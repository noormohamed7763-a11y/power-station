using FluentAssertions;
using PowerStation.Application.Tariffs;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class TariffCalculatorTests
{
    private readonly TariffCalculatorResolver _resolver = new(
    [
        new StandardUnifiedKwhCalculator(),
        new FixedFlatRateCalculator(),
        new CustomKwhRateCalculator(),
        new ExemptOrSubsidizedCalculator()
    ]);

    [Fact]
    public void StandardUnifiedKwh_NormalReading_ShouldCalculateExactYerWithNoRounding()
    {
        var plan = SubscriptionPlan.CreateStandardUnified(1, "الموحدة", weeklyFixedFee: 500L, minimumCharge: 1_500L);
        var calc = _resolver.Resolve(plan.PlanType);

        // 31.1 kWh * 437 YER = 13,590.7 -> 13,591 exact YER + 500 fixed = 14,091 YER (NO rounding to 14,100)
        var result = calc.Calculate(new TariffCalculationInput(plan, 437L, 31.1m, ReadingStatus.Normal));

        result.AppliedUnitPrice.Should().Be(437L);
        result.ConsumptionAmount.Should().Be(13_591L);
        result.FixedFees.Should().Be(500L);
        result.TotalInvoiceAmount.Should().Be(14_091L);
    }

    [Fact]
    public void StandardUnifiedKwh_LowConsumption_ShouldEnforceMinimumCharge()
    {
        var plan = SubscriptionPlan.CreateStandardUnified(1, "الموحدة", weeklyFixedFee: 500L, minimumCharge: 1_500L);
        var calc = _resolver.Resolve(plan.PlanType);

        // 1 kWh * 450 = 450 + 500 = 950 < 1,500 minimum -> 1,500
        var result = calc.Calculate(new TariffCalculationInput(plan, 450L, 1m, ReadingStatus.Normal));

        result.TotalInvoiceAmount.Should().Be(1_500L);
    }

    [Fact]
    public void StandardUnifiedKwh_ClosedHouse_ShouldChargeWeeklyFixedFeeOnlyWithNoMinimumPenalty()
    {
        var plan = SubscriptionPlan.CreateStandardUnified(1, "الموحدة", weeklyFixedFee: 500L, minimumCharge: 1_500L);
        var calc = _resolver.Resolve(plan.PlanType);

        var result = calc.Calculate(new TariffCalculationInput(plan, 450L, 0m, ReadingStatus.ClosedHouse));

        result.ConsumptionAmount.Should().Be(0L);
        result.FixedFees.Should().Be(500L);
        result.TotalInvoiceAmount.Should().Be(500L);
    }

    [Fact]
    public void StandardUnifiedKwh_FaultyMeter_ShouldBillEstimatedConsumption()
    {
        var plan = SubscriptionPlan.CreateStandardUnified(1, "الموحدة", weeklyFixedFee: 500L, minimumCharge: 1_500L);
        var calc = _resolver.Resolve(plan.PlanType);

        // Estimated average of last 4 readings: 12.5 kWh * 400 = 5,000 + 500 = 5,500
        var result = calc.Calculate(new TariffCalculationInput(plan, 400L, 12.5m, ReadingStatus.FaultyMeter));

        result.ConsumptionAmount.Should().Be(5_000L);
        result.TotalInvoiceAmount.Should().Be(5_500L);
    }

    [Fact]
    public void FixedFlatRate_ShouldChargeFixedWeeklyAmountRegardlessOfConsumption()
    {
        var plan = SubscriptionPlan.CreateFixedFlatRate(1, "مقطوعية 2 أمبير", fixedWeeklyAmount: 4_750L);
        var calc = _resolver.Resolve(plan.PlanType);

        var result = calc.Calculate(new TariffCalculationInput(plan, 500L, 99m, ReadingStatus.Normal));

        result.AppliedUnitPrice.Should().Be(0L);
        result.ConsumptionAmount.Should().Be(0L);
        result.FixedFees.Should().Be(4_750L);
        result.TotalInvoiceAmount.Should().Be(4_750L);
    }

    [Fact]
    public void CustomKwhRate_ShouldUsePlanCustomPriceInsteadOfCyclePrice()
    {
        var plan = SubscriptionPlan.CreateCustomKwhRate(1, "ورش", customKwhPrice: 385L, weeklyFixedFee: 1_000L, minimumCharge: 2_000L);
        var calc = _resolver.Resolve(plan.PlanType);

        // 10 kWh * 385 (custom) + 1,000 = 4,850 (ignores cycle price 500)
        var result = calc.Calculate(new TariffCalculationInput(plan, 500L, 10m, ReadingStatus.Normal));

        result.AppliedUnitPrice.Should().Be(385L);
        result.ConsumptionAmount.Should().Be(3_850L);
        result.TotalInvoiceAmount.Should().Be(4_850L);
    }

    [Fact]
    public void ExemptOrSubsidized_ShouldSupportBothFullExemptionAndWeeklyDiscount()
    {
        var fullyExempt = SubscriptionPlan.CreateExemptOrSubsidized(1, "مسجد", discountAmount: 0L, weeklyFixedFee: 0L);
        var subsidized = SubscriptionPlan.CreateExemptOrSubsidized(1, "حالة إنسانية", discountAmount: 3_000L, weeklyFixedFee: 500L);
        var calc = _resolver.Resolve(SubscriptionPlanType.ExemptOrSubsidized);

        var exemptResult = calc.Calculate(new TariffCalculationInput(fullyExempt, 450L, 50m, ReadingStatus.Normal));
        exemptResult.TotalInvoiceAmount.Should().Be(0L);

        // 10 * 450 + 500 - 3,000 = 2,000
        var subResult = calc.Calculate(new TariffCalculationInput(subsidized, 450L, 10m, ReadingStatus.Normal));
        subResult.TotalInvoiceAmount.Should().Be(2_000L);
    }

    [Fact]
    public void Resolver_ShouldRejectUndefinedSubscriptionPlanType()
    {
        var act = () => _resolver.Resolve((SubscriptionPlanType)99);

        act.Should().Throw<PowerStation.Domain.Exceptions.DomainException>()
            .Which.ErrorCode.Should().Be(PowerStation.Domain.Exceptions.DomainErrorCodes.InvalidPlanConfiguration);
    }
}
