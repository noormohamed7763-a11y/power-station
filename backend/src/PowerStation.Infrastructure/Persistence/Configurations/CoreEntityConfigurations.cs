using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PowerStation.Domain.Entities;

namespace PowerStation.Infrastructure.Persistence.Configurations;

public sealed class StationConfiguration : IEntityTypeConfiguration<Station>
{
    public void Configure(EntityTypeBuilder<Station> builder)
    {
        builder.ToTable("Stations");
        builder.HasKey(s => s.Id);

        builder.Property(s => s.Name).HasMaxLength(200).IsRequired();
        builder.Property(s => s.Phone).HasMaxLength(20).IsRequired();
        builder.Property(s => s.Address).HasMaxLength(400).IsRequired();
        builder.Property(s => s.DefaultKwhPrice).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.WeeklyFixedFee).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.MinimumCharge).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.DisconnectionThreshold).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.MaxOfflineCashLimit).HasColumnType("bigint");
    }
}

public sealed class UserConfiguration : IEntityTypeConfiguration<User>
{
    public void Configure(EntityTypeBuilder<User> builder)
    {
        builder.ToTable("Users");
        builder.HasKey(u => u.Id);

        builder.Property(u => u.FullName).HasMaxLength(200).IsRequired();
        builder.Property(u => u.Phone).HasMaxLength(20).IsRequired();
        builder.Property(u => u.PasswordHash).HasMaxLength(500).IsRequired();
        builder.Property(u => u.Role).HasConversion<byte>().IsRequired();

        builder.HasIndex(u => new { u.StationId, u.Phone }).IsUnique();
    }
}

public sealed class SubscriptionPlanConfiguration : IEntityTypeConfiguration<SubscriptionPlan>
{
    public void Configure(EntityTypeBuilder<SubscriptionPlan> builder)
    {
        builder.ToTable("SubscriptionPlans");
        builder.HasKey(p => p.Id);

        builder.Property(p => p.Name).HasMaxLength(150).IsRequired();
        builder.Property(p => p.PlanType).HasConversion<byte>().IsRequired();
        builder.Property(p => p.CustomKwhPrice).HasColumnType("bigint");
        builder.Property(p => p.FixedWeeklyAmount).HasColumnType("bigint");
        builder.Property(p => p.WeeklyFixedFee).HasColumnType("bigint").IsRequired();
        builder.Property(p => p.MinimumCharge).HasColumnType("bigint").IsRequired();
        builder.Property(p => p.DiscountAmount).HasColumnType("bigint").IsRequired();

        builder.HasIndex(p => new { p.StationId, p.Name }).IsUnique();
    }
}

public sealed class ZoneConfiguration : IEntityTypeConfiguration<Zone>
{
    public void Configure(EntityTypeBuilder<Zone> builder)
    {
        builder.ToTable("Zones");
        builder.HasKey(z => z.Id);

        builder.Property(z => z.Name).HasMaxLength(150).IsRequired();

        builder.HasIndex(z => new { z.StationId, z.Name }).IsUnique();
    }
}

public sealed class SubscriberConfiguration : IEntityTypeConfiguration<Subscriber>
{
    public void Configure(EntityTypeBuilder<Subscriber> builder)
    {
        builder.ToTable("Subscribers");
        builder.HasKey(s => s.Id);

        builder.Property(s => s.FullName).HasMaxLength(200).IsRequired();
        builder.Property(s => s.NormalizedName).HasMaxLength(200).IsRequired();
        builder.Property(s => s.Phone).HasMaxLength(20).IsRequired();
        builder.Property(s => s.MeterNumber).HasMaxLength(60).IsRequired();
        builder.Property(s => s.LastMeterReading).HasPrecision(12, 2).IsRequired();
        builder.Property(s => s.CachedBalance).HasColumnType("bigint").IsRequired();
        builder.Property(s => s.ServiceStatus).HasConversion<byte>().IsRequired();

        builder.HasIndex(s => new { s.StationId, s.MeterNumber }).IsUnique();
        builder.HasIndex(s => new { s.StationId, s.Phone });
        builder.HasIndex(s => new { s.StationId, s.NormalizedName });
        builder.HasIndex(s => new { s.StationId, s.ZoneId, s.RouteSequence });
    }
}

public sealed class BillingCycleConfiguration : IEntityTypeConfiguration<BillingCycle>
{
    public void Configure(EntityTypeBuilder<BillingCycle> builder)
    {
        builder.ToTable("BillingCycles");
        builder.HasKey(c => c.Id);

        builder.Property(c => c.CycleName).HasMaxLength(150).IsRequired();
        builder.Property(c => c.LockedKwhPrice).HasColumnType("bigint").IsRequired();

        builder.HasIndex(c => new { c.StationId, c.IsClosed });
    }
}
