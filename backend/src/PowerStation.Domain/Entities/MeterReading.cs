using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class MeterReading : TenantEntity
{
    public Guid ClientUuid { get; private set; }
    public long SubscriberId { get; private set; }
    public long BillingCycleId { get; private set; }
    public long ReadByUserId { get; private set; }
    public string DeviceId { get; private set; } = string.Empty;
    public decimal PreviousReading { get; private set; }
    public decimal CurrentReading { get; private set; }
    public decimal Consumption { get; private set; }
    public ReadingStatus ReadingStatus { get; private set; }
    public ReadingAnomalyType AnomalyType { get; private set; } = ReadingAnomalyType.None;
    public string? AnomalyNotes { get; private set; }
    public string? Notes { get; private set; }
    public DateTime ReadAtUtc { get; private set; }
    public DateTime SyncedAtUtc { get; private set; }

    private MeterReading()
    {
    }

    public static MeterReading Create(
        Guid clientUuid,
        long stationId,
        long subscriberId,
        long billingCycleId,
        long readByUserId,
        string deviceId,
        decimal previousReading,
        decimal currentReading,
        ReadingStatus readingStatus,
        decimal? estimatedConsumption,
        string? notes,
        DateTime readAtUtc,
        DateTime syncedAtUtc)
    {
        if (clientUuid == Guid.Empty)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف القراءة الفريد مطلوب.");
        }

        if (stationId <= 0 || subscriberId <= 0 || billingCycleId <= 0 || readByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات القراءة الأساسية غير صالحة.");
        }

        if (string.IsNullOrWhiteSpace(deviceId))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف الجهاز مطلوب.");
        }

        if (previousReading < 0m)
        {
            throw new DomainException(DomainErrorCodes.NegativeAmountNotAllowed, "القراءة السابقة لا يمكن أن تكون سالبة.");
        }

        decimal effectiveCurrentReading;
        decimal consumption;

        switch (readingStatus)
        {
            case ReadingStatus.Normal:
                if (currentReading < previousReading)
                {
                    throw new DomainException(
                        DomainErrorCodes.ReadingLowerThanPrevious,
                        "القراءة الحالية لا يمكن أن تكون أقل من القراءة السابقة.");
                }

                effectiveCurrentReading = currentReading;
                consumption = currentReading - previousReading;
                break;

            case ReadingStatus.ClosedHouse:
                effectiveCurrentReading = previousReading;
                consumption = 0m;
                break;

            case ReadingStatus.FaultyMeter:
                decimal estimated = estimatedConsumption ?? 0m;
                if (estimated < 0m)
                {
                    throw new DomainException(
                        DomainErrorCodes.NegativeAmountNotAllowed,
                        "الاستهلاك التقديري لا يمكن أن يكون سالباً.");
                }

                effectiveCurrentReading = previousReading;
                consumption = estimated;
                break;

            default:
                throw new DomainException(DomainErrorCodes.InvalidInput, "حالة القراءة غير صالحة.");
        }

        return new MeterReading
        {
            ClientUuid = clientUuid,
            StationId = stationId,
            SubscriberId = subscriberId,
            BillingCycleId = billingCycleId,
            ReadByUserId = readByUserId,
            DeviceId = deviceId.Trim(),
            PreviousReading = previousReading,
            CurrentReading = effectiveCurrentReading,
            Consumption = consumption,
            ReadingStatus = readingStatus,
            AnomalyType = ReadingAnomalyType.None,
            Notes = string.IsNullOrWhiteSpace(notes) ? null : notes.Trim(),
            ReadAtUtc = readAtUtc,
            SyncedAtUtc = syncedAtUtc
        };
    }

    public void FlagAnomaly(ReadingAnomalyType anomalyType, string notes)
    {
        if (!Enum.IsDefined(anomalyType) || anomalyType == ReadingAnomalyType.None)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidAnomalyFlag,
                "نوع التنبيه الإحصائي للقراءة غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(notes))
        {
            throw new DomainException(
                DomainErrorCodes.InvalidAnomalyFlag,
                "وصف التنبيه الإحصائي للقراءة مطلوب.");
        }

        AnomalyType = anomalyType;
        AnomalyNotes = notes.Trim();
    }
}
