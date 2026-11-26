using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using PowerStation.Domain.Entities;

namespace PowerStation.Infrastructure.Persistence.Configurations;

public sealed class PlatformAdministratorConfiguration : IEntityTypeConfiguration<PlatformAdministrator>
{
    public void Configure(EntityTypeBuilder<PlatformAdministrator> builder)
    {
        builder.ToTable("PlatformAdministrators");

        builder.HasKey(a => a.Id);

        builder.Property(a => a.FullName)
            .HasMaxLength(150)
            .IsRequired();

        builder.Property(a => a.Username)
            .HasMaxLength(100)
            .IsRequired();

        builder.Property(a => a.PasswordHash)
            .HasMaxLength(255)
            .IsRequired();

        builder.Property(a => a.IsActive)
            .IsRequired();

        builder.Property(a => a.CreatedAtUtc)
            .IsRequired();

        builder.HasIndex(a => a.Username)
            .IsUnique()
            .HasDatabaseName("UX_PlatformAdministrators_Username");
    }
}
