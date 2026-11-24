using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class MeterReplacement : TenantEntity
{
    public Guid ClientUuid { get; private set; }
    public long SubscriberId { get; private set; }
    public string OldMeterNumber { get; private set; } = string.Empty;
    public string NewMeterNumber { get; private set; } = string.Empty;
    public MeterReplacementType ReplacementType { get; private set; }
    public decimal OldMeterFinalReading { get; private set; }
    public decimal NewMeterInitialReading { get; private set; }
    public long ReplacedByUserId { get; private set; }
    public string DeviceId { get; private set; } = string.Empty;
    public string Reason { get; private set; } = string.Empty;
    public DateTime ReplacedAtUtc { get; private set; }
    public DateTime SyncedAtUtc { get; private set; }

    private MeterReplacement()
    {
    }

    public static MeterReplacement Create(
        Guid clientUuid,
        long stationId,
        long subscriberId,
        string oldMeterNumber,
        string? newMeterNumber,
        MeterReplacementType replacementType,
        decimal oldMeterFinalReading,
        decimal newMeterInitialReading,
        long replacedByUserId,
        string deviceId,
        string reason,
        DateTime replacedAtUtc,
        DateTime syncedAtUtc)
    {
        if (clientUuid == Guid.Empty)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف عملية استبدال العداد الفريد مطلوب.");
        }

        if (stationId <= 0 || subscriberId <= 0 || replacedByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات عملية استبدال العداد غير صالحة.");
        }

        if (string.IsNullOrWhiteSpace(oldMeterNumber))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم العداد السابق مطلوب.");
        }

        if (!Enum.IsDefined(replacementType))
        {
            throw new DomainException(
                DomainErrorCodes.InvalidMeterReplacement,
                "نوع عملية استبدال أو تصفير العداد غير صالح.");
        }

        if (oldMeterFinalReading < 0m || newMeterInitialReading < 0m)
        {
            throw new DomainException(
                DomainErrorCodes.NegativeAmountNotAllowed,
                "قراءات العداد لا يمكن أن تكون سالبة.");
        }

        if (string.IsNullOrWhiteSpace(deviceId))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف الجهاز مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(reason))
        {
            throw new DomainException(
                DomainErrorCodes.MeterReplacementReasonRequired,
                "يجب إدخال سبب استبدال أو دورة تصفير العداد.");
        }

        string resolvedNewMeter = replacementType switch
        {
            MeterReplacementType.BurntOrFaulty when string.IsNullOrWhiteSpace(newMeterNumber) =>
                throw new DomainException(
                    DomainErrorCodes.InvalidMeterReplacement,
                    "رقم العداد الجديد مطلوب عند استبدال عداد تالف أو محترق."),
            MeterReplacementType.BurntOrFaulty => newMeterNumber!.Trim(),
            MeterReplacementType.Rollover9999To0000 =>
                string.IsNullOrWhiteSpace(newMeterNumber) ? oldMeterNumber.Trim() : newMeterNumber.Trim(),
            _ => throw new DomainException(DomainErrorCodes.InvalidMeterReplacement, "نوع الاستبدال غير مدعوم.")
        };

        return new MeterReplacement
        {
            ClientUuid = clientUuid,
            StationId = stationId,
            SubscriberId = subscriberId,
            OldMeterNumber = oldMeterNumber.Trim(),
            NewMeterNumber = resolvedNewMeter,
            ReplacementType = replacementType,
            OldMeterFinalReading = oldMeterFinalReading,
            NewMeterInitialReading = newMeterInitialReading,
            ReplacedByUserId = replacedByUserId,
            DeviceId = deviceId.Trim(),
            Reason = reason.Trim(),
            ReplacedAtUtc = replacedAtUtc,
            SyncedAtUtc = syncedAtUtc
        };
    }
}
