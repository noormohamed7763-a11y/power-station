using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Utilities;
using PowerStation.Application.Features.Auth;
using PowerStation.Application.Features.SuperAdmin;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Infrastructure.Persistence;

namespace PowerStation.Integration.Tests;

public sealed record SeededTestData(
    long StationAId,
    long AdminAId,
    long EmployeeAId,
    long SubscriberA1Id,
    long SubscriberADebtId,
    long StationBId,
    long AdminBId,
    long SubscriberB1Id);

public sealed class TestWebApplicationFactory : WebApplicationFactory<Program>, IAsyncLifetime
{
    public static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    private readonly string _databaseName = $"PowerStation_Test_{Guid.NewGuid():N}";
    private string ConnectionString =>
        $"Server=(localdb)\\MSSQLLocalDB;Database={_databaseName};Trusted_Connection=True;TrustServerCertificate=True;Pooling=False;";

    public SeededTestData Seeded { get; private set; } = null!;

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing");
        builder.UseSetting("ConnectionStrings:DefaultConnection", ConnectionString);
        builder.UseSetting("Jwt:Issuer", "PowerStation.API");
        builder.UseSetting("Jwt:Audience", "PowerStation.Clients");
        builder.UseSetting("Jwt:SigningKey", "PowerStation_IntegrationTest_Signing_Key_Min32Bytes_2026!");
        builder.UseSetting("Jwt:AccessTokenMinutes", "15");
        builder.UseSetting("Jwt:RefreshTokenDays", "30");

        builder.ConfigureServices(services =>
        {
            var descriptor = services.SingleOrDefault(
                d => d.ServiceType == typeof(DbContextOptions<AppDbContext>));
            if (descriptor is not null)
            {
                services.Remove(descriptor);
            }

            services.AddDbContext<AppDbContext>(options =>
                options.UseSqlServer(ConnectionString));
        });
    }

    public async Task InitializeAsync()
    {
        using var scope = Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var hasher = scope.ServiceProvider.GetRequiredService<IPasswordHasher>();
        var now = DateTime.UtcNow;

        await db.Database.EnsureCreatedAsync();

        // Platform SuperAdmin
        var superAdmin = PlatformAdministrator.Create(
            "مدير المنصة للاختبار",
            "superadmin",
            hasher.Hash("SuperAdmin@1234"),
            now);
        await db.PlatformAdministrators.AddAsync(superAdmin);

        // Station A
        var stationA = Station.Create(
            "محطة أ التجارية", "777000100", "صنعاء", 437L, 500L, 1_500L,
            disconnectionThreshold: 30_000L, maxOverdueWeeks: 3,
            maxOfflineCashLimit: 200_000L, maxOfflineHoursLimit: 24,
            licenseExpiresAtUtc: now.AddYears(1), createdAtUtc: now);

        // Station B (isolated tenant)
        var stationB = Station.Create(
            "محطة ب التجارية", "777000200", "عدن", 500L, 500L, 1_500L,
            disconnectionThreshold: 25_000L, maxOverdueWeeks: 2,
            maxOfflineCashLimit: null, maxOfflineHoursLimit: null,
            licenseExpiresAtUtc: now.AddYears(1), createdAtUtc: now);

        await db.Stations.AddRangeAsync([stationA, stationB]);
        await db.SaveChangesAsync();

        var adminA = User.Create(stationA.Id, "مدير محطة أ", "777100001", hasher.Hash("AdminA@123"), UserRole.Admin, now);
        var empA = User.Create(stationA.Id, "محصل محطة أ", "777100002", hasher.Hash("EmpA@123"), UserRole.Employee, now);
        var adminB = User.Create(stationB.Id, "مدير محطة ب", "777200001", hasher.Hash("AdminB@123"), UserRole.Admin, now);

        await db.Users.AddRangeAsync([adminA, empA, adminB]);

        var planA = SubscriptionPlan.CreateStandardUnified(stationA.Id, "الموحدة أ", 500L, 1_500L);
        var planB = SubscriptionPlan.CreateStandardUnified(stationB.Id, "الموحدة ب", 500L, 1_500L);
        await db.SubscriptionPlans.AddRangeAsync([planA, planB]);

        var zoneA = Zone.Create(stationA.Id, "حارة أ", 1);
        var zoneB = Zone.Create(stationB.Id, "حارة ب", 1);
        await db.Zones.AddRangeAsync([zoneA, zoneB]);

        var cycleA = BillingCycle.Open(stationA.Id, "الأسبوع 47", 437L, now);
        var cycleB = BillingCycle.Open(stationB.Id, "الأسبوع 47 ب", 500L, now);
        await db.BillingCycles.AddRangeAsync([cycleA, cycleB]);
        await db.SaveChangesAsync();

        var subA1 = Subscriber.Create(
            stationA.Id, zoneA.Id, planA.Id, 1,
            "أحمد علي", YemeniDataNormalizer.NormalizeArabicText("أحمد علي"),
            "771111111", "MA-101", 100m, now);

        var subADebt = Subscriber.Create(
            stationA.Id, zoneA.Id, planA.Id, 2,
            "صالح مديون", YemeniDataNormalizer.NormalizeArabicText("صالح مديون"),
            "771111112", "MA-102", 200m, now);

        var subB1 = Subscriber.Create(
            stationB.Id, zoneB.Id, planB.Id, 1,
            "مشترك محطة ب", YemeniDataNormalizer.NormalizeArabicText("مشترك محطة ب"),
            "772222221", "MB-201", 50m, now);

        await db.Subscribers.AddRangeAsync([subA1, subADebt, subB1]);
        await db.SaveChangesAsync();

        // Give subADebt an opening debt >= 30,000 so it appears on Station A's Disconnection List
        var debtEntry = subADebt.ApplyLedgerMovement(
            LedgerEntryType.OpeningBalance, 35_000L, null, adminA.Id, "مديونية سابقة", now);
        await db.LedgerEntries.AddAsync(debtEntry);
        await db.SaveChangesAsync();

        Seeded = new SeededTestData(
            stationA.Id, adminA.Id, empA.Id, subA1.Id, subADebt.Id,
            stationB.Id, adminB.Id, subB1.Id);
    }

    public new async Task DisposeAsync()
    {
        try
        {
            using var scope = Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            await db.Database.EnsureDeletedAsync();
        }
        catch
        {
            // Best-effort cleanup of isolated LocalDB test database
        }

        await base.DisposeAsync();
    }

    public static async Task<AuthResponse> LoginAsync(HttpClient client, string phone, string password)
    {
        var response = await client.PostAsJsonAsync("/api/v1/auth/login", new LoginCommand(phone, password));
        response.EnsureSuccessStatusCode();

        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<AuthResponse>>(JsonOptions);
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", envelope!.Data!.AccessToken);

        return envelope.Data;
    }

    public static async Task<SuperAdminAuthResponse> LoginSuperAdminAsync(
        HttpClient client,
        string username,
        string password)
    {
        var response = await client.PostAsJsonAsync(
            "/api/v1/super-admin/auth/login",
            new SuperAdminLoginCommand(username, password));
        response.EnsureSuccessStatusCode();

        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<SuperAdminAuthResponse>>(JsonOptions);
        client.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", envelope!.Data!.AccessToken);

        return envelope.Data;
    }
}
