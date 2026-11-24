using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class CashSettlement : TenantEntity
{
    public long EmployeeUserId { get; private set; }
    public long ApprovedByAdminId { get; private set; }
    public long TotalCollectedAmount { get; private set; }
    public int ReceiptsCount { get; private set; }
    public string? Notes { get; private set; }
    public DateTime SettledAtUtc { get; private set; }

    private CashSettlement()
    {
    }

    public static CashSettlement Create(
        long stationId,
        long employeeUserId,
        long approvedByAdminId,
        UserRole approverRole,
        long totalCollectedAmount,
        int receiptsCount,
        string? notes,
        DateTime settledAtUtc)
    {
        if (approverRole != UserRole.Admin)
        {
            throw new DomainException(
                DomainErrorCodes.AdminApprovalRequired,
                "تصفية العهدة النقدية متاحة للمدير فقط.");
        }

        if (stationId <= 0 || employeeUserId <= 0 || approvedByAdminId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidSettlement, "معرفات تصفية العهدة غير صالحة.");
        }

        if (totalCollectedAmount <= 0 || receiptsCount <= 0)
        {
            throw new DomainException(
                DomainErrorCodes.InvalidSettlement,
                "إجمالي المبلغ وعدد السندات في التصفية يجب أن يكونا أكبر من صفر.");
        }

        return new CashSettlement
        {
            StationId = stationId,
            EmployeeUserId = employeeUserId,
            ApprovedByAdminId = approvedByAdminId,
            TotalCollectedAmount = totalCollectedAmount,
            ReceiptsCount = receiptsCount,
            Notes = string.IsNullOrWhiteSpace(notes) ? null : notes.Trim(),
            SettledAtUtc = settledAtUtc
        };
    }
}
