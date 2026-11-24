using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class Subscriber : TenantEntity
{
    public long ZoneId { get; private set; }
    public long SubscriptionPlanId { get; private set; }
    public int RouteSequence { get; private set; }
    public string FullName { get; private set; } = string.Empty;
    public string NormalizedName { get; private set; } = string.Empty;
    public string Phone { get; private set; } = string.Empty;
    public string? PreviousPhone { get; private set; }
    public DateTime? PhoneUpdatedAtUtc { get; private set; }
    public string MeterNumber { get; private set; } = string.Empty;
    public decimal LastMeterReading { get; private set; }
    public long CachedBalance { get; private set; }
    public ServiceStatus ServiceStatus { get; private set; }
    public DateTime UpdatedAt { get; private set; }
    public DateTime CreatedAt { get; private set; }

    private Subscriber()
    {
    }

    public static Subscriber Create(
        long stationId,
        long zoneId,
        long subscriptionPlanId,
        int routeSequence,
        string fullName,
        string normalizedName,
        string phone,
        string meterNumber,
        decimal initialMeterReading,
        DateTime createdAtUtc)
    {
        if (stationId <= 0 || zoneId <= 0 || subscriptionPlanId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات المحطة والمنطقة وخطة الاشتراك مطلوبة.");
        }

        if (routeSequence < 0)
        {
            throw new DomainException(DomainErrorCodes.NegativeAmountNotAllowed, "ترتيب المسار لا يمكن أن يكون سالباً.");
        }

        if (string.IsNullOrWhiteSpace(fullName) || string.IsNullOrWhiteSpace(normalizedName))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المشترك مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(meterNumber))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم العداد مطلوب.");
        }

        if (initialMeterReading < 0m)
        {
            throw new DomainException(DomainErrorCodes.NegativeAmountNotAllowed, "القراءة الافتتاحية للعداد لا يمكن أن تكون سالبة.");
        }

        return new Subscriber
        {
            StationId = stationId,
            ZoneId = zoneId,
            SubscriptionPlanId = subscriptionPlanId,
            RouteSequence = routeSequence,
            FullName = fullName.Trim(),
            NormalizedName = normalizedName.Trim(),
            Phone = phone?.Trim() ?? string.Empty,
            MeterNumber = meterNumber.Trim(),
            LastMeterReading = initialMeterReading,
            CachedBalance = 0L,
            ServiceStatus = ServiceStatus.Active,
            UpdatedAt = createdAtUtc,
            CreatedAt = createdAtUtc
        };
    }

    public LedgerEntry ApplyLedgerMovement(
        LedgerEntryType entryType,
        long amount,
        long? referenceId,
        long createdByUserId,
        string description,
        DateTime createdAtUtc)
    {
        ValidateLedgerMovementSign(entryType, amount);

        if (createdByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المستخدم المنفذ للحركة مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(description))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "وصف الحركة المالية مطلوب.");
        }

        long newBalance;
        try
        {
            newBalance = checked(CachedBalance + amount);
        }
        catch (OverflowException)
        {
            throw new DomainException(DomainErrorCodes.BalanceOverflow, "تجاوز الرصيد الحد المسموح به.");
        }

        CachedBalance = newBalance;
        UpdatedAt = createdAtUtc;

        return LedgerEntry.Create(
            StationId,
            Id,
            entryType,
            referenceId,
            amount,
            newBalance,
            createdByUserId,
            description.Trim(),
            createdAtUtc);
    }

    public void UpdateLastMeterReading(decimal newReading, DateTime updatedAtUtc)
    {
        if (newReading < LastMeterReading)
        {
            throw new DomainException(
                DomainErrorCodes.ReadingLowerThanPrevious,
                "القراءة الجديدة للعداد لا يمكن أن تكون أقل من آخر قراءة مسجلة.");
        }

        LastMeterReading = newReading;
        UpdatedAt = updatedAtUtc;
    }

    public void ChangeServiceStatus(ServiceStatus status, DateTime updatedAtUtc)
    {
        if (!Enum.IsDefined(status))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "حالة الخدمة غير صالحة.");
        }

        ServiceStatus = status;
        UpdatedAt = updatedAtUtc;
    }

    public void ChangeSubscriptionPlan(long subscriptionPlanId, DateTime updatedAtUtc)
    {
        if (subscriptionPlanId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف خطة الاشتراك غير صالح.");
        }

        SubscriptionPlanId = subscriptionPlanId;
        UpdatedAt = updatedAtUtc;
    }

    public void UpdateDetails(
        string fullName,
        string normalizedName,
        string phone,
        long zoneId,
        int routeSequence,
        DateTime updatedAtUtc)
    {
        if (string.IsNullOrWhiteSpace(fullName) || string.IsNullOrWhiteSpace(normalizedName))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المشترك مطلوب.");
        }

        if (zoneId <= 0 || routeSequence < 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "بيانات المنطقة أو ترتيب المسار غير صالحة.");
        }

        FullName = fullName.Trim();
        NormalizedName = normalizedName.Trim();
        Phone = phone?.Trim() ?? string.Empty;
        ZoneId = zoneId;
        RouteSequence = routeSequence;
        UpdatedAt = updatedAtUtc;
    }

    public bool UpdatePhone(
        string normalizedNewPhone,
        DateTime changedAtUtc,
        DateTime? recordUpdatedAtUtc = null)
    {
        if (string.IsNullOrWhiteSpace(normalizedNewPhone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم الهاتف الجديد مطلوب.");
        }

        string trimmedNew = normalizedNewPhone.Trim();

        if (PhoneUpdatedAtUtc.HasValue && changedAtUtc <= PhoneUpdatedAtUtc.Value)
        {
            return false;
        }

        if (string.Equals(Phone, trimmedNew, StringComparison.Ordinal))
        {
            return false;
        }

        if (!string.IsNullOrEmpty(Phone))
        {
            PreviousPhone = Phone;
        }

        Phone = trimmedNew;
        PhoneUpdatedAtUtc = changedAtUtc;
        UpdatedAt = recordUpdatedAtUtc ?? changedAtUtc;
        return true;
    }

    public void ReplaceMeter(
        string? newMeterNumber,
        decimal newMeterInitialReading,
        DateTime updatedAtUtc)
    {
        if (newMeterInitialReading < 0m)
        {
            throw new DomainException(
                DomainErrorCodes.NegativeAmountNotAllowed,
                "القراءة الافتتاحية للعداد الجديد لا يمكن أن تكون سالبة.");
        }

        if (!string.IsNullOrWhiteSpace(newMeterNumber))
        {
            MeterNumber = newMeterNumber.Trim();
        }

        LastMeterReading = newMeterInitialReading;
        UpdatedAt = updatedAtUtc;
    }

    private static void ValidateLedgerMovementSign(LedgerEntryType entryType, long amount)
    {
        switch (entryType)
        {
            case LedgerEntryType.WeeklyInvoiceDebit:
            case LedgerEntryType.ExtraFeeDebit:
            case LedgerEntryType.PaymentReversalDebit:
                if (amount <= 0)
                {
                    throw new DomainException(
                        DomainErrorCodes.InvalidLedgerEntrySign,
                        "الحركات المدينة يجب أن تكون بمبلغ موجب أكبر من صفر.");
                }
                break;

            case LedgerEntryType.PaymentCredit:
                if (amount >= 0)
                {
                    throw new DomainException(
                        DomainErrorCodes.InvalidLedgerEntrySign,
                        "حركة السداد الدائنة يجب أن تكون بمبلغ سالب.");
                }
                break;

            case LedgerEntryType.OpeningBalance:
            case LedgerEntryType.ReadingAdjustment:
                if (amount == 0)
                {
                    throw new DomainException(
                        DomainErrorCodes.InvalidLedgerEntrySign,
                        "مبلغ الحركة المالية لا يمكن أن يكون صفراً.");
                }
                break;

            default:
                throw new DomainException(DomainErrorCodes.InvalidInput, "نوع الحركة المالية غير صالح.");
        }
    }
}
