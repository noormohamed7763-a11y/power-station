namespace PowerStation.Domain.Enums;

public enum SubscriptionPlanType : byte
{
    StandardUnifiedKwh = 1,
    FixedFlatRate = 2,
    CustomKwhRate = 3,
    ExemptOrSubsidized = 4
}
