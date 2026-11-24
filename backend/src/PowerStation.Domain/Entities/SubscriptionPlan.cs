using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class SubscriptionPlan : TenantEntity
{
    public string Name { get; private set; } = string.Empty;
    public SubscriptionPlanType PlanType { get; private set; }
    public long? CustomKwhPrice { get; private set; }
    public long? FixedWeeklyAmount { get; private set; }
    public long WeeklyFixedFee { get; private set; }
    public long MinimumCharge { get; private set; }
    public long DiscountAmount { get; private set; }
    public bool IsDefault { get; private set; }
    public bool IsActive { get; private set; }

    private SubscriptionPlan()
    {
    }

    public static SubscriptionPlan CreateStandardUnified(
        long stationId,
        string name,
        long weeklyFixedFee,
        long minimumCharge,
        bool isDefault = true)
    {
        ValidateCommon(stationId, name);

        if (weeklyFixedFee < 0 || minimumCharge < 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                "الرسوم الثابتة والحد الأدنى لا يمكن أن تكون سالبة.");
        }

        return new SubscriptionPlan
        {
            StationId = stationId,
            Name = name.Trim(),
            PlanType = SubscriptionPlanType.StandardUnifiedKwh,
            WeeklyFixedFee = weeklyFixedFee,
            MinimumCharge = minimumCharge,
            IsDefault = isDefault,
            IsActive = true
        };
    }

    public static SubscriptionPlan CreateFixedFlatRate(
        long stationId,
        string name,
        long fixedWeeklyAmount,
        bool isDefault = false)
    {
        ValidateCommon(stationId, name);

        if (fixedWeeklyAmount < 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                "المبلغ الأسبوعي المقطوع لا يمكن أن يكون سالباً.");
        }

        return new SubscriptionPlan
        {
            StationId = stationId,
            Name = name.Trim(),
            PlanType = SubscriptionPlanType.FixedFlatRate,
            FixedWeeklyAmount = fixedWeeklyAmount,
            IsDefault = isDefault,
            IsActive = true
        };
    }

    public static SubscriptionPlan CreateCustomKwhRate(
        long stationId,
        string name,
        long customKwhPrice,
        long weeklyFixedFee = 0,
        long minimumCharge = 0,
        bool isDefault = false)
    {
        ValidateCommon(stationId, name);

        if (customKwhPrice <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                "سعر الكيلووات المخصص يجب أن يكون أكبر من صفر.");
        }

        if (weeklyFixedFee < 0 || minimumCharge < 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                "الرسوم الثابتة والحد الأدنى لا يمكن أن تكون سالبة.");
        }

        return new SubscriptionPlan
        {
            StationId = stationId,
            Name = name.Trim(),
            PlanType = SubscriptionPlanType.CustomKwhRate,
            CustomKwhPrice = customKwhPrice,
            WeeklyFixedFee = weeklyFixedFee,
            MinimumCharge = minimumCharge,
            IsDefault = isDefault,
            IsActive = true
        };
    }

    public static SubscriptionPlan CreateExemptOrSubsidized(
        long stationId,
        string name,
        long discountAmount = 0,
        long weeklyFixedFee = 0,
        bool isDefault = false)
    {
        ValidateCommon(stationId, name);

        if (discountAmount < 0 || weeklyFixedFee < 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidPlanConfiguration,
                "قيمة الإعفاء والرسوم الثابتة لا يمكن أن تكون سالبة.");
        }

        return new SubscriptionPlan
        {
            StationId = stationId,
            Name = name.Trim(),
            PlanType = SubscriptionPlanType.ExemptOrSubsidized,
            DiscountAmount = discountAmount,
            WeeklyFixedFee = weeklyFixedFee,
            IsDefault = isDefault,
            IsActive = true
        };
    }

    public void SetAsDefault(bool isDefault) => IsDefault = isDefault;

    public void Deactivate() => IsActive = false;

    public void Activate() => IsActive = true;

    private static void ValidateCommon(long stationId, string name)
    {
        if (stationId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المحطة غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(name))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم خطة الاشتراك مطلوب.");
        }
    }
}
