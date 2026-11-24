using PowerStation.Domain.Common;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class Zone : TenantEntity
{
    public string Name { get; private set; } = string.Empty;
    public int SortOrder { get; private set; }

    private Zone()
    {
    }

    public static Zone Create(long stationId, string name, int sortOrder)
    {
        if (stationId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المحطة غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(name))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المنطقة مطلوب.");
        }

        if (sortOrder < 0)
        {
            throw new DomainException(DomainErrorCodes.NegativeAmountNotAllowed, "ترتيب المنطقة لا يمكن أن يكون سالباً.");
        }

        return new Zone
        {
            StationId = stationId,
            Name = name.Trim(),
            SortOrder = sortOrder
        };
    }

    public void Rename(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المنطقة مطلوب.");
        }

        Name = name.Trim();
    }

    public void ChangeSortOrder(int sortOrder)
    {
        if (sortOrder < 0)
        {
            throw new DomainException(DomainErrorCodes.NegativeAmountNotAllowed, "ترتيب المنطقة لا يمكن أن يكون سالباً.");
        }

        SortOrder = sortOrder;
    }
}
