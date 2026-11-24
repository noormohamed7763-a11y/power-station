using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class SmsOutboxMessage : TenantEntity
{
    public const int MaxMessageBodyLength = 320;

    public long? SubscriberId { get; private set; }
    public string RecipientPhone { get; private set; } = string.Empty;
    public string MessageBody { get; private set; } = string.Empty;
    public SmsMessageType MessageType { get; private set; }
    public SmsPriority Priority { get; private set; }
    public SmsStatus Status { get; private set; }
    public int AttemptCount { get; private set; }
    public string? LastError { get; private set; }
    public string? ReferenceKey { get; private set; }
    public DateTime CreatedAtUtc { get; private set; }
    public DateTime? ClaimedAtUtc { get; private set; }
    public DateTime? SentAtUtc { get; private set; }

    private SmsOutboxMessage()
    {
    }

    public static SmsOutboxMessage Create(
        long stationId,
        long? subscriberId,
        string recipientPhone,
        string messageBody,
        SmsMessageType messageType,
        SmsPriority priority,
        string? referenceKey,
        DateTime createdAtUtc)
    {
        if (stationId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المحطة للرسالة النصية مطلوب.");
        }

        if (subscriberId.HasValue && subscriberId.Value <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المشترك غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(recipientPhone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم هاتف المستلم مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(messageBody))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "نص الرسالة مطلوب.");
        }

        string trimmedBody = messageBody.Trim();
        if (trimmedBody.Length > MaxMessageBodyLength)
        {
            throw new DomainException(
                DomainErrorCodes.SmsMessageTooLong,
                $"نص الرسالة يتجاوز الحد الأقصى المسموح ({MaxMessageBodyLength} حرفاً).");
        }

        if (!Enum.IsDefined(messageType) || !Enum.IsDefined(priority))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "نوع الرسالة أو أولويتها غير صالح.");
        }

        return new SmsOutboxMessage
        {
            StationId = stationId,
            SubscriberId = subscriberId,
            RecipientPhone = recipientPhone.Trim(),
            MessageBody = trimmedBody,
            MessageType = messageType,
            Priority = priority,
            Status = SmsStatus.Pending,
            AttemptCount = 0,
            ReferenceKey = string.IsNullOrWhiteSpace(referenceKey) ? null : referenceKey.Trim(),
            CreatedAtUtc = createdAtUtc
        };
    }

    public void Claim(DateTime utcNow)
    {
        if (Status is not (SmsStatus.Pending or SmsStatus.Claimed))
        {
            throw new DomainException(
                DomainErrorCodes.SmsInvalidStateTransition,
                "لا يمكن سحب رسالة تم إرسالها أو فشلها نهائياً.");
        }

        Status = SmsStatus.Claimed;
        ClaimedAtUtc = utcNow;
        AttemptCount++;
    }

    public void MarkSent(DateTime utcNow)
    {
        if (Status == SmsStatus.Sent)
        {
            throw new DomainException(
                DomainErrorCodes.SmsInvalidStateTransition,
                "تم تأكيد إرسال هذه الرسالة مسبقاً.");
        }

        Status = SmsStatus.Sent;
        SentAtUtc = utcNow;
        LastError = null;
    }

    public void MarkFailed(string error, DateTime utcNow)
    {
        if (Status == SmsStatus.Sent)
        {
            throw new DomainException(
                DomainErrorCodes.SmsInvalidStateTransition,
                "لا يمكن تحويل رسالة مرسلة إلى فاشلة.");
        }

        Status = SmsStatus.Failed;
        LastError = string.IsNullOrWhiteSpace(error)
            ? "فشل إرسال الرسالة عبر بوابة الهاتف."
            : error.Trim();
        ClaimedAtUtc ??= utcNow;
    }

    public void ResetToPending()
    {
        if (Status == SmsStatus.Sent)
        {
            throw new DomainException(
                DomainErrorCodes.SmsInvalidStateTransition,
                "لا يمكن إعادة جدولة رسالة تم إرسالها مسبقاً.");
        }

        Status = SmsStatus.Pending;
        ClaimedAtUtc = null;
    }

    public void UpdateRecipientPhone(string normalizedPhone)
    {
        if (Status != SmsStatus.Pending)
        {
            throw new DomainException(
                DomainErrorCodes.SmsInvalidStateTransition,
                "لا يمكن تعديل رقم مستلم الرسالة إلا عندما تكون قيد الانتظار.");
        }

        if (string.IsNullOrWhiteSpace(normalizedPhone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم الهاتف الجديد للمستلم مطلوب.");
        }

        RecipientPhone = normalizedPhone.Trim();
    }
}
