using PowerStation.Domain.Common;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class SubscriberPhoneHistory : TenantEntity
{
    public Guid ClientUuid { get; private set; }
    public long SubscriberId { get; private set; }
    public string OldPhone { get; private set; } = string.Empty;
    public string NewPhone { get; private set; } = string.Empty;
    public long ChangedByUserId { get; private set; }
    public string DeviceId { get; private set; } = string.Empty;
    public string Reason { get; private set; } = string.Empty;
    public DateTime ChangedAtUtc { get; private set; }
    public DateTime SyncedAtUtc { get; private set; }

    private SubscriberPhoneHistory()
    {
    }

    public static SubscriberPhoneHistory Create(
        Guid clientUuid,
        long stationId,
        long subscriberId,
        string oldPhone,
        string newPhone,
        long changedByUserId,
        string deviceId,
        string reason,
        DateTime changedAtUtc,
        DateTime syncedAtUtc)
    {
        if (clientUuid == Guid.Empty)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف سجل تغيير الهاتف الفريد مطلوب.");
        }

        if (stationId <= 0 || subscriberId <= 0 || changedByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات تغيير رقم الهاتف غير صالحة.");
        }

        if (string.IsNullOrWhiteSpace(newPhone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم الهاتف الجديد مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(deviceId))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف الجهاز مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(reason))
        {
            throw new DomainException(
                DomainErrorCodes.PhoneChangeReasonRequired,
                "يجب إدخال سبب واضح لتغيير رقم هاتف المشترك.");
        }

        return new SubscriberPhoneHistory
        {
            ClientUuid = clientUuid,
            StationId = stationId,
            SubscriberId = subscriberId,
            OldPhone = oldPhone?.Trim() ?? string.Empty,
            NewPhone = newPhone.Trim(),
            ChangedByUserId = changedByUserId,
            DeviceId = deviceId.Trim(),
            Reason = reason.Trim(),
            ChangedAtUtc = changedAtUtc,
            SyncedAtUtc = syncedAtUtc
        };
    }
}
