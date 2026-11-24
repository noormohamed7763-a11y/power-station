using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class Payment : TenantEntity
{
    public Guid ClientReceiptUuid { get; private set; }
    public string LocalReceiptCode { get; private set; } = string.Empty;
    public long SubscriberId { get; private set; }
    public long CollectedByUserId { get; private set; }
    public string DeviceId { get; private set; } = string.Empty;
    public long? SettlementId { get; private set; }
    public long AmountPaid { get; private set; }
    public int PrintCount { get; private set; }
    public PaymentStatus Status { get; private set; }
    public long? CancellationRequestedByUserId { get; private set; }
    public long? CancellationApprovedByAdminId { get; private set; }
    public string? CancellationReason { get; private set; }
    public DateTime? CancelledAtUtc { get; private set; }
    public DateTime CollectedAtUtc { get; private set; }
    public DateTime SyncedAtUtc { get; private set; }

    public bool IsSettled => SettlementId.HasValue;
    public bool IsOriginalPrint => PrintCount <= 1;
    public bool CountsTowardCustody =>
        !IsSettled && (Status == PaymentStatus.Active || Status == PaymentStatus.PendingCancellation);

    private Payment()
    {
    }

    public static Payment Create(
        Guid clientReceiptUuid,
        string localReceiptCode,
        long stationId,
        long subscriberId,
        long collectedByUserId,
        string deviceId,
        long amountPaid,
        int initialPrintCount,
        DateTime collectedAtUtc,
        DateTime syncedAtUtc)
    {
        if (clientReceiptUuid == Guid.Empty)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف السند الفريد مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(localReceiptCode))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم السند المحلي مطلوب.");
        }

        if (stationId <= 0 || subscriberId <= 0 || collectedByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات السند الأساسية غير صالحة.");
        }

        if (string.IsNullOrWhiteSpace(deviceId))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف الجهاز مطلوب.");
        }

        if (amountPaid <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.ZeroOrNegativeAmountNotAllowed,
                "المبلغ المدفوع يجب أن يكون أكبر من صفر.");
        }

        if (initialPrintCount < 1)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidInput,
                "عدد مرات الطباعة الأولي يجب أن يكون 1 على الأقل.");
        }

        return new Payment
        {
            ClientReceiptUuid = clientReceiptUuid,
            LocalReceiptCode = localReceiptCode.Trim(),
            StationId = stationId,
            SubscriberId = subscriberId,
            CollectedByUserId = collectedByUserId,
            DeviceId = deviceId.Trim(),
            AmountPaid = amountPaid,
            PrintCount = initialPrintCount,
            Status = PaymentStatus.Active,
            CollectedAtUtc = collectedAtUtc,
            SyncedAtUtc = syncedAtUtc
        };
    }

    public int RecordPrint()
    {
        PrintCount++;
        return PrintCount;
    }

    public void RequestCancellation(long requestedByUserId, string reason)
    {
        if (IsSettled)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentAlreadySettled,
                "لا يمكن إلغاء سند تم تصفية عهدته مسبقاً.");
        }

        if (Status != PaymentStatus.Active)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentNotActive,
                "يمكن طلب الإلغاء للسندات النشطة فقط.");
        }

        if (requestedByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف مقدم طلب الإلغاء غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(reason))
        {
            throw new DomainException(
                DomainErrorCodes.CancellationReasonRequired,
                "يجب إدخال سبب طلب إلغاء السند.");
        }

        Status = PaymentStatus.PendingCancellation;
        CancellationRequestedByUserId = requestedByUserId;
        CancellationReason = reason.Trim();
    }

    public void ApproveCancellation(long approvedByUserId, UserRole approverRole, DateTime cancelledAtUtc)
    {
        if (approverRole != UserRole.Admin)
        {
            throw new DomainException(
                DomainErrorCodes.AdminApprovalRequired,
                "اعتماد إلغاء السند متاح للمدير فقط.");
        }

        if (IsSettled)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentAlreadySettled,
                "لا يمكن إلغاء سند تم تصفية عهدته مسبقاً.");
        }

        if (Status != PaymentStatus.PendingCancellation)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentNotPendingCancellation,
                "السند ليس بانتظار اعتماد الإلغاء.");
        }

        if (approvedByUserId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المدير المعتمد غير صالح.");
        }

        Status = PaymentStatus.Cancelled;
        CancellationApprovedByAdminId = approvedByUserId;
        CancelledAtUtc = cancelledAtUtc;
    }

    public void RejectCancellation(UserRole reviewerRole)
    {
        if (reviewerRole != UserRole.Admin)
        {
            throw new DomainException(
                DomainErrorCodes.AdminApprovalRequired,
                "رفض طلب إلغاء السند متاح للمدير فقط.");
        }

        if (Status != PaymentStatus.PendingCancellation)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentNotPendingCancellation,
                "السند ليس بانتظار اعتماد الإلغاء.");
        }

        Status = PaymentStatus.Active;
        CancellationRequestedByUserId = null;
        CancellationReason = null;
    }

    public void AssignToSettlement(long settlementId)
    {
        if (IsSettled)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentAlreadySettled,
                "السند مرتبط بتصفية عهدة مسبقاً.");
        }

        if (Status != PaymentStatus.Active)
        {
            throw new DomainException(
                DomainErrorCodes.PaymentNotActive,
                "لا يمكن تصفية سند ملغى أو قيد طلب الإلغاء.");
        }

        if (settlementId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidSettlement, "معرف تصفية العهدة غير صالح.");
        }

        SettlementId = settlementId;
    }
}
