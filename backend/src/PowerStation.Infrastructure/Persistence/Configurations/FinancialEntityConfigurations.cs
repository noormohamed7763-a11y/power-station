using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PowerStation.Domain.Entities;
using PowerStation.Infrastructure.Persistence.Entities;

namespace PowerStation.Infrastructure.Persistence.Configurations;

public sealed class MeterReadingConfiguration : IEntityTypeConfiguration<MeterReading>
{
    public void Configure(EntityTypeBuilder<MeterReading> builder)
    {
        builder.ToTable("MeterReadings");
        builder.HasKey(r => r.Id);

        builder.Property(r => r.DeviceId).HasMaxLength(100).IsRequired();
        builder.Property(r => r.PreviousReading).HasPrecision(12, 2).IsRequired();
        builder.Property(r => r.CurrentReading).HasPrecision(12, 2).IsRequired();
        builder.Property(r => r.Consumption).HasPrecision(12, 2).IsRequired();
        builder.Property(r => r.ReadingStatus).HasConversion<byte>().IsRequired();
        builder.Property(r => r.AnomalyType).HasConversion<byte>().IsRequired();
        builder.Property(r => r.AnomalyNotes).HasMaxLength(500);
        builder.Property(r => r.Notes).HasMaxLength(500);

        builder.HasIndex(r => r.ClientUuid).IsUnique();
        builder.HasIndex(r => new { r.StationId, r.SubscriberId, r.BillingCycleId });
        builder.HasIndex(r => new { r.StationId, r.AnomalyType, r.ReadAtUtc })
            .IsDescending(false, false, true);
    }
}

public sealed class InvoiceConfiguration : IEntityTypeConfiguration<Invoice>
{
    public void Configure(EntityTypeBuilder<Invoice> builder)
    {
        builder.ToTable("Invoices");
        builder.HasKey(i => i.Id);

        builder.Property(i => i.AppliedUnitPrice).HasColumnType("bigint").IsRequired();
        builder.Property(i => i.ConsumptionAmount).HasColumnType("bigint").IsRequired();
        builder.Property(i => i.FixedFees).HasColumnType("bigint").IsRequired();
        builder.Property(i => i.TotalInvoiceAmount).HasColumnType("bigint").IsRequired();

        builder.HasIndex(i => i.MeterReadingId).IsUnique();
        builder.HasIndex(i => new { i.StationId, i.SubscriberId, i.BillingCycleId });
    }
}

public sealed class CashSettlementConfiguration : IEntityTypeConfiguration<CashSettlement>
{
    public void Configure(EntityTypeBuilder<CashSettlement> builder)
    {
        builder.ToTable("CashSettlements");
        builder.HasKey(s => s.Id);

        builder.Property(s => s.TotalCollectedAmount).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.Notes).HasMaxLength(500);

        builder.HasIndex(s => new { s.StationId, s.EmployeeUserId, s.SettledAtUtc });
    }
}

public sealed class PaymentConfiguration : IEntityTypeConfiguration<Payment>
{
    public void Configure(EntityTypeBuilder<Payment> builder)
    {
        builder.ToTable("Payments");
        builder.HasKey(p => p.Id);

        builder.Property(p => p.LocalReceiptCode).HasMaxLength(60).IsRequired();
        builder.Property(p => p.DeviceId).HasMaxLength(100).IsRequired();
        builder.Property(p => p.AmountPaid).HasColumnType("bigint").IsRequired();
        builder.Property(p => p.Status).HasConversion<byte>().IsRequired();
        builder.Property(p => p.CancellationReason).HasMaxLength(500);

        builder.Ignore(p => p.IsSettled);
        builder.Ignore(p => p.IsOriginalPrint);
        builder.Ignore(p => p.CountsTowardCustody);

        builder.HasIndex(p => p.ClientReceiptUuid).IsUnique();
        builder.HasIndex(p => new { p.StationId, p.CollectedByUserId, p.SettlementId })
            .HasFilter("[Status] IN (1, 2)");
    }
}

public sealed class LedgerEntryConfiguration : IEntityTypeConfiguration<LedgerEntry>
{
    public void Configure(EntityTypeBuilder<LedgerEntry> builder)
    {
        builder.ToTable("LedgerEntries");
        builder.HasKey(l => l.Id);

        builder.Property(l => l.EntryType).HasConversion<byte>().IsRequired();
        builder.Property(l => l.Amount).HasColumnType("bigint").IsRequired();
        builder.Property(l => l.BalanceAfter).HasColumnType("bigint").IsRequired();
        builder.Property(l => l.Description).HasMaxLength(500).IsRequired();

        builder.HasIndex(l => new { l.StationId, l.SubscriberId, l.Id })
            .IsDescending(false, false, true);
    }
}

public sealed class RefreshTokenConfiguration : IEntityTypeConfiguration<RefreshTokenRecord>
{
    public void Configure(EntityTypeBuilder<RefreshTokenRecord> builder)
    {
        builder.ToTable("RefreshTokens");
        builder.HasKey(t => t.Id);

        builder.Property(t => t.TokenHash).HasMaxLength(128).IsRequired();
        builder.Property(t => t.ReplacedByTokenHash).HasMaxLength(128);

        builder.HasIndex(t => t.TokenHash).IsUnique();
        builder.HasIndex(t => new { t.UserId, t.RevokedAtUtc });
    }
}

public sealed class SmsOutboxConfiguration : IEntityTypeConfiguration<SmsOutboxMessage>
{
    public void Configure(EntityTypeBuilder<SmsOutboxMessage> builder)
    {
        builder.ToTable("SmsOutbox");
        builder.HasKey(m => m.Id);

        builder.Property(m => m.RecipientPhone).HasMaxLength(15).IsUnicode(false).IsRequired();
        builder.Property(m => m.MessageBody).HasMaxLength(SmsOutboxMessage.MaxMessageBodyLength).IsRequired();
        builder.Property(m => m.MessageType).HasConversion<byte>().IsRequired();
        builder.Property(m => m.Priority).HasConversion<byte>().IsRequired();
        builder.Property(m => m.Status).HasConversion<byte>().IsRequired();
        builder.Property(m => m.LastError).HasMaxLength(500);
        builder.Property(m => m.ReferenceKey).HasMaxLength(120).IsUnicode(false);

        builder.HasIndex(m => new { m.StationId, m.Status, m.Priority, m.CreatedAtUtc });
        builder.HasIndex(m => new { m.StationId, m.SubscriberId, m.Status });
        builder.HasIndex(m => new { m.StationId, m.ReferenceKey })
            .IsUnique()
            .HasFilter("[ReferenceKey] IS NOT NULL");
    }
}
