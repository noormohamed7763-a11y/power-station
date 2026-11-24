using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;

namespace PowerStation.Domain.Entities;

public sealed class LedgerEntry : TenantEntity
{
    public long SubscriberId { get; private set; }
    public LedgerEntryType EntryType { get; private set; }
    public long? ReferenceId { get; private set; }
    public long Amount { get; private set; }
    public long BalanceAfter { get; private set; }
    public long CreatedByUserId { get; private set; }
    public string Description { get; private set; } = string.Empty;
    public DateTime CreatedAtUtc { get; private set; }

    private LedgerEntry()
    {
    }

    internal static LedgerEntry Create(
        long stationId,
        long subscriberId,
        LedgerEntryType entryType,
        long? referenceId,
        long amount,
        long balanceAfter,
        long createdByUserId,
        string description,
        DateTime createdAtUtc)
    {
        return new LedgerEntry
        {
            StationId = stationId,
            SubscriberId = subscriberId,
            EntryType = entryType,
            ReferenceId = referenceId,
            Amount = amount,
            BalanceAfter = balanceAfter,
            CreatedByUserId = createdByUserId,
            Description = description,
            CreatedAtUtc = createdAtUtc
        };
    }
}
