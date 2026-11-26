using Microsoft.EntityFrameworkCore;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Infrastructure.Persistence;

public sealed class DatabaseSeeder
{
    private readonly AppDbContext _db;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IDateTimeProvider _dateTimeProvider;

    public DatabaseSeeder(
        AppDbContext db,
        IPasswordHasher passwordHasher,
        IDateTimeProvider dateTimeProvider)
    {
        _db = db;
        _passwordHasher = passwordHasher;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task SeedDevelopmentAsync(CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;

        // Seed Development-only SuperAdmin if none exists yet
        if (!await _db.PlatformAdministrators.AsNoTracking().AnyAsync(ct))
        {
            var devSuperAdmin = PlatformAdministrator.Create(
                fullName: "مدير المنصة (تطوير)",
                username: "superadmin",
                passwordHash: _passwordHasher.Hash("SuperAdmin@1234"),
                createdAtUtc: now);

            await _db.PlatformAdministrators.AddAsync(devSuperAdmin, ct);
            await _db.SaveChangesAsync(ct);
        }

        // Explicitly unauthenticated Development-only seeding flow
        if (await _db.Stations.IgnoreQueryFilters().AnyAsync(ct))
        {
            return;
        }

        var station = Station.Create(
            name: "محطة الأمل الكهربائية التجارية",
            phone: "777000100",
            address: "صنعاء - شارع الستين",
            defaultKwhPrice: 450L,
            weeklyFixedFee: 500L,
            minimumCharge: 1_500L,
            disconnectionThreshold: 30_000L,
            maxOverdueWeeks: 3,
            maxOfflineCashLimit: 250_000L,
            maxOfflineHoursLimit: 24,
            licenseExpiresAtUtc: now.AddYears(1),
            createdAtUtc: now);

        await _db.Stations.AddAsync(station, ct);
        await _db.SaveChangesAsync(ct);

        var admin = User.Create(
            station.Id,
            "مدير المحطة",
            "777000001",
            _passwordHasher.Hash("Admin@1234"),
            UserRole.Admin,
            now);

        var employee = User.Create(
            station.Id,
            "أحمد المحصل",
            "777000002",
            _passwordHasher.Hash("Emp@1234"),
            UserRole.Employee,
            now);

        await _db.Users.AddRangeAsync([admin, employee], ct);

        var standardPlan = SubscriptionPlan.CreateStandardUnified(
            station.Id,
            "التعرفة الموحدة",
            weeklyFixedFee: 500L,
            minimumCharge: 1_500L,
            isDefault: true);

        var flatPlan = SubscriptionPlan.CreateFixedFlatRate(
            station.Id,
            "مقطوعية 2 أمبير",
            fixedWeeklyAmount: 5_000L,
            isDefault: false);

        await _db.SubscriptionPlans.AddRangeAsync([standardPlan, flatPlan], ct);

        var zone = Zone.Create(station.Id, "حارة النصر", sortOrder: 1);
        await _db.Zones.AddAsync(zone, ct);

        var cycle = BillingCycle.Open(station.Id, "الأسبوع الأول", 450L, now);
        await _db.BillingCycles.AddAsync(cycle, ct);
        await _db.SaveChangesAsync(ct);

        var sub1 = Subscriber.Create(
            station.Id,
            zone.Id,
            standardPlan.Id,
            routeSequence: 1,
            fullName: "علي محمد صالح",
            normalizedName: YemeniDataNormalizer.NormalizeArabicText("علي محمد صالح"),
            phone: "771111111",
            meterNumber: "M-1001",
            initialMeterReading: 100m,
            createdAtUtc: now);

        var sub2 = Subscriber.Create(
            station.Id,
            zone.Id,
            flatPlan.Id,
            routeSequence: 2,
            fullName: "حسين عبدالله ناصر",
            normalizedName: YemeniDataNormalizer.NormalizeArabicText("حسين عبدالله ناصر"),
            phone: "772222222",
            meterNumber: "M-1002",
            initialMeterReading: 0m,
            createdAtUtc: now);

        await _db.Subscribers.AddRangeAsync([sub1, sub2], ct);
        await _db.SaveChangesAsync(ct);
    }

    public async Task<bool> EnsureProductionSuperAdminBootstrapAsync(
        string? username,
        string? password,
        string? fullName,
        CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(username) || string.IsNullOrWhiteSpace(password))
        {
            return false;
        }

        if (await _db.PlatformAdministrators.AsNoTracking().AnyAsync(ct))
        {
            return false;
        }

        var admin = PlatformAdministrator.Create(
            string.IsNullOrWhiteSpace(fullName) ? "مدير المنصة" : fullName.Trim(),
            username,
            _passwordHasher.Hash(password),
            _dateTimeProvider.UtcNow);

        await _db.PlatformAdministrators.AddAsync(admin, ct);
        await _db.SaveChangesAsync(ct);
        return true;
    }
}
