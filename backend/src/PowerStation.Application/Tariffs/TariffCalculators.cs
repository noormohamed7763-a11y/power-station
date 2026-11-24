using System.Collections.Frozen;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Tariffs;

internal static class TariffMath
{
    /// <summary>
    /// Converts decimal kWh * unitPrice to exact integer Yemeni Rial with NO rounding to 50 or 100 YER.
    /// </summary>
    public static long ToExactYer(decimal consumption, long unitPrice)
    {
        if (consumption <= 0m || unitPrice <= 0L)
        {
            return 0L;
        }

        return checked((long)Math.Round(consumption * unitPrice, 0, MidpointRounding.AwayFromZero));
    }
}

public sealed class StandardUnifiedKwhCalculator : ITariffCalculator
{
    public SubscriptionPlanType SupportedPlanType => SubscriptionPlanType.StandardUnifiedKwh;

    public TariffCalculationResult Calculate(TariffCalculationInput input)
    {
        long unitPrice = input.CycleLockedKwhPrice;
        long fixedFees = input.Plan.WeeklyFixedFee;

        if (input.ReadingStatus == ReadingStatus.ClosedHouse)
        {
            return new TariffCalculationResult(unitPrice, 0L, fixedFees, fixedFees);
        }

        long consumptionAmount = TariffMath.ToExactYer(input.Consumption, unitPrice);
        long rawTotal = checked(consumptionAmount + fixedFees);
        long total = Math.Max(rawTotal, input.Plan.MinimumCharge);

        return new TariffCalculationResult(unitPrice, consumptionAmount, fixedFees, total);
    }
}

public sealed class FixedFlatRateCalculator : ITariffCalculator
{
    public SubscriptionPlanType SupportedPlanType => SubscriptionPlanType.FixedFlatRate;

    public TariffCalculationResult Calculate(TariffCalculationInput input)
    {
        long fixedWeekly = input.Plan.FixedWeeklyAmount ?? 0L;
        return new TariffCalculationResult(0L, 0L, fixedWeekly, fixedWeekly);
    }
}

public sealed class CustomKwhRateCalculator : ITariffCalculator
{
    public SubscriptionPlanType SupportedPlanType => SubscriptionPlanType.CustomKwhRate;

    public TariffCalculationResult Calculate(TariffCalculationInput input)
    {
        long unitPrice = input.Plan.CustomKwhPrice ?? input.CycleLockedKwhPrice;
        long fixedFees = input.Plan.WeeklyFixedFee;

        if (input.ReadingStatus == ReadingStatus.ClosedHouse)
        {
            return new TariffCalculationResult(unitPrice, 0L, fixedFees, fixedFees);
        }

        long consumptionAmount = TariffMath.ToExactYer(input.Consumption, unitPrice);
        long rawTotal = checked(consumptionAmount + fixedFees);
        long total = Math.Max(rawTotal, input.Plan.MinimumCharge);

        return new TariffCalculationResult(unitPrice, consumptionAmount, fixedFees, total);
    }
}

public sealed class ExemptOrSubsidizedCalculator : ITariffCalculator
{
    public SubscriptionPlanType SupportedPlanType => SubscriptionPlanType.ExemptOrSubsidized;

    public TariffCalculationResult Calculate(TariffCalculationInput input)
    {
        long fixedFees = input.Plan.WeeklyFixedFee;

        // Fully exempt (e.g. mosques / charities with DiscountAmount == 0)
        if (input.Plan.DiscountAmount == 0L)
        {
            return new TariffCalculationResult(0L, 0L, fixedFees, fixedFees);
        }

        long unitPrice = input.CycleLockedKwhPrice;
        long consumptionAmount = input.ReadingStatus == ReadingStatus.ClosedHouse
            ? 0L
            : TariffMath.ToExactYer(input.Consumption, unitPrice);

        long subtotal = checked(consumptionAmount + fixedFees);
        long total = Math.Max(0L, subtotal - input.Plan.DiscountAmount);

        return new TariffCalculationResult(unitPrice, consumptionAmount, fixedFees, total);
    }
}

public sealed class TariffCalculatorResolver : ITariffCalculatorResolver
{
    private readonly FrozenDictionary<SubscriptionPlanType, ITariffCalculator> _calculators;

    public TariffCalculatorResolver(IEnumerable<ITariffCalculator> calculators)
    {
        ArgumentNullException.ThrowIfNull(calculators);
        _calculators = calculators.ToFrozenDictionary(c => c.SupportedPlanType);
    }

    public ITariffCalculator Resolve(SubscriptionPlanType planType)
    {
        if (!Enum.IsDefined(planType) || !_calculators.TryGetValue(planType, out var calculator))
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                $"لا توجد استراتيجية احتساب تعرفة لنوع الاشتراك: {planType}.");
        }

        return calculator;
    }
}
