using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Infrastructure.Persistence;
using PowerStation.Infrastructure.Persistence.Repositories;
using PowerStation.Infrastructure.Security;
using PowerStation.Infrastructure.Services;

namespace PowerStation.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructureServices(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        string? connectionString = configuration.GetConnectionString("DefaultConnection");

        services.AddDbContext<AppDbContext>(options =>
            options.UseSqlServer(connectionString));

        services.AddScoped<IUnitOfWork>(sp => sp.GetRequiredService<AppDbContext>());

        // Repositories
        services.AddScoped<IPlatformRepository, PlatformRepository>();
        services.AddScoped<IStationRepository, StationRepository>();
        services.AddScoped<IUserRepository, UserRepository>();
        services.AddScoped<ISubscriptionPlanRepository, SubscriptionPlanRepository>();
        services.AddScoped<IZoneRepository, ZoneRepository>();
        services.AddScoped<ISubscriberRepository, SubscriberRepository>();
        services.AddScoped<IBillingCycleRepository, BillingCycleRepository>();
        services.AddScoped<IMeterReadingRepository, MeterReadingRepository>();
        services.AddScoped<IInvoiceRepository, InvoiceRepository>();
        services.AddScoped<IPaymentRepository, PaymentRepository>();
        services.AddScoped<ILedgerRepository, LedgerRepository>();
        services.AddScoped<ICashSettlementRepository, CashSettlementRepository>();
        services.AddScoped<ISubscriberPhoneHistoryRepository, SubscriberPhoneHistoryRepository>();
        services.AddScoped<IMeterReplacementRepository, MeterReplacementRepository>();
        services.AddScoped<ISmsOutboxRepository, SmsOutboxRepository>();

        // File Import Services (.xlsx & .csv)
        services.AddSingleton<SubscriberImportFileService>();
        services.AddSingleton<ISubscriberImportFileParser>(sp => sp.GetRequiredService<SubscriberImportFileService>());
        services.AddSingleton<ISubscriberImportTemplateGenerator>(sp => sp.GetRequiredService<SubscriberImportFileService>());

        // Security & System Services
        var jwtSection = configuration.GetSection(JwtOptions.SectionName);
        services.Configure<JwtOptions>(options =>
        {
            options.Issuer = jwtSection[nameof(JwtOptions.Issuer)] ?? options.Issuer;
            options.Audience = jwtSection[nameof(JwtOptions.Audience)] ?? options.Audience;
            options.SigningKey = jwtSection[nameof(JwtOptions.SigningKey)] ?? options.SigningKey;
            if (int.TryParse(jwtSection[nameof(JwtOptions.AccessTokenMinutes)], out int accessMins))
            {
                options.AccessTokenMinutes = accessMins;
            }
            if (int.TryParse(jwtSection[nameof(JwtOptions.RefreshTokenDays)], out int refreshDays))
            {
                options.RefreshTokenDays = refreshDays;
            }
        });
        services.AddScoped<ITokenService, JwtTokenService>();
        services.AddSingleton<IPasswordHasher, BCryptPasswordHasher>();
        services.AddSingleton<IDateTimeProvider, SystemDateTimeProvider>();
        services.AddScoped<IDatabaseHealthChecker, DatabaseHealthChecker>();
        services.AddScoped<DatabaseSeeder>();

        return services;
    }
}
