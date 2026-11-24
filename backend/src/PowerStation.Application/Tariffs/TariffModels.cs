using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tariffs;

public readonly record struct TariffCalculationInput(
    SubscriptionPlan Plan,
    long CycleLockedKwhPrice,
    decimal Consumption,
    ReadingStatus ReadingStatus);

public readonly record struct TariffCalculationResult(
    long AppliedUnitPrice,
    long ConsumptionAmount,
    long FixedFees,
    long TotalInvoiceAmount);

public interface ITariffCalculator
{
    SubscriptionPlanType SupportedPlanType { get; }
    TariffCalculationResult Calculate(TariffCalculationInput input);
}

public interface ITariffCalculatorResolver
{
    ITariffCalculator Resolve(SubscriptionPlanType planType);
}
