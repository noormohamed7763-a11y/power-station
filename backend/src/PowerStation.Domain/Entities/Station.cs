using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class Station : Entity
{
    public const int LicenseGracePeriodDays = 7;
    public const int AutoPauseSmsFailureThreshold = 5;
    public const int PerpetualLicenseYearThreshold = 2090;

    public string Name { get; private set; } = string.Empty;
    public string Phone { get; private set; } = string.Empty;
    public string Address { get; private set; } = string.Empty;
    public long DefaultKwhPrice { get; private set; }
    public long WeeklyFixedFee { get; private set; }
    public long MinimumCharge { get; private set; }
    public long DisconnectionThreshold { get; private set; }
    public int MaxOverdueWeeks { get; private set; }
    public long? MaxOfflineCashLimit { get; private set; }
    public int? MaxOfflineHoursLimit { get; private set; }
    public bool IsSmsEnabled { get; private set; }
    public bool SendPhoneChangeAlertToOldNumber { get; private set; } = true;
    public string? SmsGatewayApiKeyHash { get; private set; }
    public int ConsecutiveSmsFailures { get; private set; }
    public bool IsSmsGatewayPaused { get; private set; }
    public DateTime? LastSmsGatewayHeartbeatUtc { get; private set; }
    public DateTime LicenseExpiresAt { get; private set; }
    public bool IsActive { get; private set; }
    public DateTime CreatedAt { get; private set; }

    private Station()
    {
    }

    public static Station Create(
        string name,
        string phone,
        string address,
        long defaultKwhPrice,
        long weeklyFixedFee,
        long minimumCharge,
        long disconnectionThreshold,
        int maxOverdueWeeks,
        long? maxOfflineCashLimit,
        int? maxOfflineHoursLimit,
        DateTime licenseExpiresAtUtc,
        DateTime createdAtUtc)
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المحطة مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(phone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم هاتف المحطة مطلوب.");
        }

        ValidateBillingDefaults(defaultKwhPrice, weeklyFixedFee, minimumCharge);
        ValidateDisconnectionCriteria(disconnectionThreshold, maxOverdueWeeks);
        ValidateOfflineCaps(maxOfflineCashLimit, maxOfflineHoursLimit);

        return new Station
        {
            Name = name.Trim(),
            Phone = phone.Trim(),
            Address = address?.Trim() ?? string.Empty,
            DefaultKwhPrice = defaultKwhPrice,
            WeeklyFixedFee = weeklyFixedFee,
            MinimumCharge = minimumCharge,
            DisconnectionThreshold = disconnectionThreshold,
            MaxOverdueWeeks = maxOverdueWeeks,
            MaxOfflineCashLimit = maxOfflineCashLimit,
            MaxOfflineHoursLimit = maxOfflineHoursLimit,
            IsSmsEnabled = false,
            SendPhoneChangeAlertToOldNumber = true,
            ConsecutiveSmsFailures = 0,
            IsSmsGatewayPaused = false,
            LicenseExpiresAt = licenseExpiresAtUtc,
            IsActive = true,
            CreatedAt = createdAtUtc
        };
    }

    public void UpdateBillingDefaults(long defaultKwhPrice, long weeklyFixedFee, long minimumCharge)
    {
        ValidateBillingDefaults(defaultKwhPrice, weeklyFixedFee, minimumCharge);

        DefaultKwhPrice = defaultKwhPrice;
        WeeklyFixedFee = weeklyFixedFee;
        MinimumCharge = minimumCharge;
    }

    public void ConfigureDisconnectionCriteria(long disconnectionThreshold, int maxOverdueWeeks)
    {
        ValidateDisconnectionCriteria(disconnectionThreshold, maxOverdueWeeks);

        DisconnectionThreshold = disconnectionThreshold;
        MaxOverdueWeeks = maxOverdueWeeks;
    }

    public void ConfigureOfflineCaps(long? maxOfflineCashLimit, int? maxOfflineHoursLimit)
    {
        ValidateOfflineCaps(maxOfflineCashLimit, maxOfflineHoursLimit);

        MaxOfflineCashLimit = maxOfflineCashLimit;
        MaxOfflineHoursLimit = maxOfflineHoursLimit;
    }

    public void ConfigureSmsSettings(bool isSmsEnabled, bool sendPhoneChangeAlertToOldNumber)
    {
        IsSmsEnabled = isSmsEnabled;
        SendPhoneChangeAlertToOldNumber = sendPhoneChangeAlertToOldNumber;
    }

    public void SetSmsGatewayApiKeyHash(string hash)
    {
        if (string.IsNullOrWhiteSpace(hash))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "تجزئة مفتاح بوابة الرسائل مطلوبة.");
        }

        SmsGatewayApiKeyHash = hash.Trim();
    }

    public void RecordSmsSuccess(DateTime utcNow)
    {
        ConsecutiveSmsFailures = 0;
        IsSmsGatewayPaused = false;
        LastSmsGatewayHeartbeatUtc = utcNow;
    }

    public void RecordSmsFailure(DateTime utcNow)
    {
        ConsecutiveSmsFailures++;
        LastSmsGatewayHeartbeatUtc = utcNow;

        if (ConsecutiveSmsFailures >= AutoPauseSmsFailureThreshold)
        {
            IsSmsGatewayPaused = true;
        }
    }

    public void ResumeSmsGateway()
    {
        IsSmsGatewayPaused = false;
        ConsecutiveSmsFailures = 0;
    }

    public void RecordGatewayHeartbeat(DateTime utcNow)
    {
        LastSmsGatewayHeartbeatUtc = utcNow;
    }

    public bool IsPerpetualLicense => LicenseExpiresAt.Year >= PerpetualLicenseYearThreshold;

    public void RenewLicense(DateTime newLicenseExpiresAtUtc, bool reactivate = true)
    {
        if (newLicenseExpiresAtUtc == default)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidLicenseExpiry,
                "تاريخ انتهاء الترخيص غير صالح.");
        }

        LicenseExpiresAt = newLicenseExpiresAtUtc;
        if (reactivate)
        {
            IsActive = true;
        }
    }

    public void Suspend() => IsActive = false;

    public void Reactivate() => IsActive = true;

    public void Deactivate() => Suspend();

    public void Activate() => Reactivate();

    public LicenseStatus EvaluateLicenseStatus(DateTime utcNow)
    {
        if (!IsActive)
        {
            return LicenseStatus.Suspended;
        }

        if (utcNow <= LicenseExpiresAt)
        {
            return LicenseStatus.Active;
        }

        if (utcNow <= LicenseExpiresAt.AddDays(LicenseGracePeriodDays))
        {
            return LicenseStatus.GracePeriod;
        }

        return LicenseStatus.Expired;
    }

    public bool CanAcceptNewOperations(DateTime utcNow)
    {
        var status = EvaluateLicenseStatus(utcNow);
        return status is LicenseStatus.Active or LicenseStatus.GracePeriod;
    }

    public int GetDaysRemaining(DateTime utcNow)
    {
        var status = EvaluateLicenseStatus(utcNow);
        return status switch
        {
            LicenseStatus.Active => Math.Max(0, (int)Math.Ceiling((LicenseExpiresAt - utcNow).TotalDays)),
            LicenseStatus.GracePeriod => Math.Max(0, (int)Math.Ceiling((LicenseExpiresAt.AddDays(LicenseGracePeriodDays) - utcNow).TotalDays)),
            _ => 0
        };
    }

    public LicenseStatus EvaluateLicense(DateTime utcNow) => EvaluateLicenseStatus(utcNow);

    public bool IsLicenseUsable(DateTime utcNow) => CanAcceptNewOperations(utcNow);

    public bool ShouldDisconnect(long cachedBalance, int unpaidOverdueWeeks, ServiceStatus serviceStatus)
    {
        if (serviceStatus != ServiceStatus.Active)
        {
            return false;
        }

        bool exceedsDebtThreshold = DisconnectionThreshold > 0 && cachedBalance >= DisconnectionThreshold;
        bool exceedsOverdueWeeks = MaxOverdueWeeks > 0 && unpaidOverdueWeeks >= MaxOverdueWeeks;

        return exceedsDebtThreshold || exceedsOverdueWeeks;
    }

    public bool IsOfflineCashCapExceeded(long unsyncedCashCollected) =>
        MaxOfflineCashLimit.HasValue && unsyncedCashCollected >= MaxOfflineCashLimit.Value;

    public bool IsOfflineHoursCapExceeded(double offlineElapsedHours) =>
        MaxOfflineHoursLimit.HasValue && offlineElapsedHours >= MaxOfflineHoursLimit.Value;

    private static void ValidateBillingDefaults(long defaultKwhPrice, long weeklyFixedFee, long minimumCharge)
    {
        if (defaultKwhPrice <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.ZeroOrNegativeAmountNotAllowed,
                "سعر الكيلووات الافتراضي يجب أن يكون أكبر من صفر.");
        }

        if (weeklyFixedFee < 0 || minimumCharge < 0)
        {
            throw new DomainException(
                DomainErrorCodes.NegativeAmountNotAllowed,
                "الرسوم الثابتة والحد الأدنى لا يمكن أن تكون سالبة.");
        }
    }

    private static void ValidateDisconnectionCriteria(long disconnectionThreshold, int maxOverdueWeeks)
    {
        if (disconnectionThreshold < 0 || maxOverdueWeeks < 0)
        {
            throw new DomainException(
                DomainErrorCodes.NegativeAmountNotAllowed,
                "معايير الفصل لا يمكن أن تكون سالبة.");
        }
    }

    private static void ValidateOfflineCaps(long? maxOfflineCashLimit, int? maxOfflineHoursLimit)
    {
        if (maxOfflineCashLimit.HasValue && maxOfflineCashLimit.Value <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidOfflineCapConfiguration,
                "الحد الأقصى للتحصيل بدون إنترنت يجب أن يكون أكبر من صفر عند تفعيله.");
        }

        if (maxOfflineHoursLimit.HasValue && maxOfflineHoursLimit.Value <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidOfflineCapConfiguration,
                "الحد الأقصى لساعات العمل بدون إنترنت يجب أن يكون أكبر من صفر عند تفعيله.");
        }
    }
}
