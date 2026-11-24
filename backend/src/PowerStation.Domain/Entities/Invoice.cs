using PowerStation.Domain.Common;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class Invoice : TenantEntity
{
    public long SubscriberId { get; private set; }
    public long MeterReadingId { get; private set; }
    public long BillingCycleId { get; private set; }
    public long AppliedUnitPrice { get; private set; }
    public long ConsumptionAmount { get; private set; }
    public long FixedFees { get; private set; }
    public long TotalInvoiceAmount { get; private set; }
    public DateTime CreatedAtUtc { get; private set; }

    private Invoice()
    {
    }

    public static Invoice Create(
        long stationId,
        long subscriberId,
        long meterReadingId,
        long billingCycleId,
        long appliedUnitPrice,
        long consumptionAmount,
        long fixedFees,
        long totalInvoiceAmount,
        DateTime createdAtUtc)
    {
        if (stationId <= 0 || subscriberId <= 0 || meterReadingId <= 0 || billingCycleId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرفات الفاتورة الأساسية غير صالحة.");
        }

        if (appliedUnitPrice < 0 || consumptionAmount < 0 || fixedFees < 0 || totalInvoiceAmount < 0)
        {
            throw new DomainException(
                DomainErrorCodes.NegativeAmountNotAllowed,
                "مبالغ الفاتورة لا يمكن أن تكون سالبة.");
        }

        return new Invoice
        {
            StationId = stationId,
            SubscriberId = subscriberId,
            MeterReadingId = meterReadingId,
            BillingCycleId = billingCycleId,
            AppliedUnitPrice = appliedUnitPrice,
            ConsumptionAmount = consumptionAmount,
            FixedFees = fixedFees,
            TotalInvoiceAmount = totalInvoiceAmount,
            CreatedAtUtc = createdAtUtc
        };
    }
}
