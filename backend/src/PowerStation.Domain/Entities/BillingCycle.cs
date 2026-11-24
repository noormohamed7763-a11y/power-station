using PowerStation.Domain.Common;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class BillingCycle : TenantEntity
{
    public string CycleName { get; private set; } = string.Empty;
    public long LockedKwhPrice { get; private set; }
    public bool IsClosed { get; private set; }
    public DateTime StartedAt { get; private set; }
    public DateTime? ClosedAt { get; private set; }

    private BillingCycle()
    {
    }

    public static BillingCycle Open(
        long stationId,
        string cycleName,
        long lockedKwhPrice,
        DateTime startedAtUtc)
    {
        if (stationId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المحطة غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(cycleName))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم دورة الفوترة مطلوب.");
        }

        if (lockedKwhPrice <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.ZeroOrNegativeAmountNotAllowed,
                "سعر الكيلووات المقفل للدورة يجب أن يكون أكبر من صفر.");
        }

        return new BillingCycle
        {
            StationId = stationId,
            CycleName = cycleName.Trim(),
            LockedKwhPrice = lockedKwhPrice,
            IsClosed = false,
            StartedAt = startedAtUtc
        };
    }

    public void Close(DateTime closedAtUtc)
    {
        if (IsClosed)
        {
            throw new DomainException(
                DomainErrorCodes.BillingCycleAlreadyClosed,
                "دورة الفوترة مغلقة مسبقاً.");
        }

        IsClosed = true;
        ClosedAt = closedAtUtc;
    }
}
