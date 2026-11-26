using System.Net;
using System.Net.Http.Json;
using FluentAssertions;
using Microsoft.Extensions.Configuration;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.API.Security;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Custody;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.SuperAdmin;
using PowerStation.Application.Features.Sync;
using PowerStation.Domain.Enums;

namespace PowerStation.Integration.Tests;

public sealed class Phase5LicensingAndHardeningIntegrationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public Phase5LicensingAndHardeningIntegrationTests(TestWebApplicationFactory factory)
    {
        _factory = factory;
    }

    [Fact]
    public async Task SuperAdminProvisioningAndFairLicensingLifecycle_ShouldBlockNewOpsWhenExpiredWhileAllowingPaymentsAndCustody()
    {
        using var superClient = _factory.CreateClient();
        var superAuth = await TestWebApplicationFactory.LoginSuperAdminAsync(
            superClient,
            "superadmin",
            "SuperAdmin@1234");
        superAuth.Username.Should().Be("superadmin");

        // 1. Provision a brand-new station in one ACID call
        var provisionCmd = new ProvisionStationCommand(
            StationName: "محطة المستقبل التجارية",
            StationPhone: "777555100",
            Address: "تعز - شارع جمال",
            DefaultKwhPrice: 500L,
            WeeklyFixedFee: 500L,
            MinimumCharge: 1_500L,
            DisconnectionThreshold: 30_000L,
            MaxOverdueWeeks: 3,
            LicenseExpiresAtUtc: DateTime.UtcNow.AddDays(30),
            AdminFullName: "مدير محطة المستقبل",
            AdminPhone: "777555001",
            AdminPassword: "FutureAdmin@123");

        var provisionResponse = await superClient.PostAsJsonAsync("/api/v1/super-admin/stations", provisionCmd);
        provisionResponse.StatusCode.Should().Be(HttpStatusCode.OK);
        var provisionEnvelope = await provisionResponse.Content.ReadFromJsonAsync<ApiResponse<ProvisionStationResultDto>>(
            TestWebApplicationFactory.JsonOptions);
        provisionEnvelope!.Success.Should().BeTrue();
        var provisioned = provisionEnvelope.Data!;
        provisioned.LicenseStatus.Should().Be(LicenseStatus.Active);
        provisioned.DefaultPlanId.Should().BeGreaterThan(0);
        provisioned.InitialZoneId.Should().BeGreaterThan(0);
        provisioned.InitialBillingCycleId.Should().BeGreaterThan(0);

        // Verify SuperAdmin overview lists the newly provisioned station
        var listResp = await superClient.GetAsync("/api/v1/super-admin/stations");
        listResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var listEnvelope = await listResp.Content.ReadFromJsonAsync<ApiResponse<List<StationOverviewDto>>>(
            TestWebApplicationFactory.JsonOptions);
        listEnvelope!.Data.Should().Contain(s => s.StationId == provisioned.StationId && s.LicenseStatus == LicenseStatus.Active);

        // 2. New Station Admin logs in immediately and sees Active license
        using var adminClient = _factory.CreateClient();
        var adminAuth = await TestWebApplicationFactory.LoginAsync(adminClient, "777555001", "FutureAdmin@123");
        adminAuth.License.Should().NotBeNull();
        adminAuth.License!.Status.Should().Be(LicenseStatus.Active);

        // Create Employee and Subscriber while Active
        var createEmpResp = await adminClient.PostAsJsonAsync(
            "/api/v1/admin/users",
            new CreateEmployeeCommand("محصل المستقبل", "777555002", "FutureEmp@123"));
        createEmpResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var empEnvelope = await createEmpResp.Content.ReadFromJsonAsync<ApiResponse<EmployeeDto>>(
            TestWebApplicationFactory.JsonOptions);
        long empUserId = empEnvelope!.Data!.Id;

        var createSubResp = await adminClient.PostAsJsonAsync(
            "/api/v1/subscribers",
            new CreateSubscriberCommand(
                provisioned.InitialZoneId,
                provisioned.DefaultPlanId,
                RouteSequence: 1,
                FullName: "مشترك تجريبي",
                Phone: "771555111",
                MeterNumber: "FUT-101",
                InitialMeterReading: 100m,
                OpeningBalance: 10_000L));
        createSubResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var subEnvelope = await createSubResp.Content.ReadFromJsonAsync<ApiResponse<SubscriberDto>>(
            TestWebApplicationFactory.JsonOptions);
        long subscriberId = subEnvelope!.Data!.Id;

        // 3. SuperAdmin expires the license past the 7-day grace period
        var expireResp = await superClient.PutAsJsonAsync(
            $"/api/v1/super-admin/stations/{provisioned.StationId}/license",
            new UpdateStationLicenseRequest(DateTime.UtcNow.AddDays(-10), Reactivate: true));
        expireResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var expireEnvelope = await expireResp.Content.ReadFromJsonAsync<ApiResponse<LicenseSummaryDto>>(
            TestWebApplicationFactory.JsonOptions);
        expireEnvelope!.Data!.Status.Should().Be(LicenseStatus.Expired);

        // 4. Verify new subscriber creation is BLOCKED with Arabic error
        var blockedSubResp = await adminClient.PostAsJsonAsync(
            "/api/v1/subscribers",
            new CreateSubscriberCommand(
                provisioned.InitialZoneId,
                provisioned.DefaultPlanId,
                RouteSequence: 2,
                FullName: "مشترك مرفوض",
                Phone: "771555222",
                MeterNumber: "FUT-102",
                InitialMeterReading: 0m,
                OpeningBalance: 0L));
        blockedSubResp.StatusCode.Should().Be(HttpStatusCode.Forbidden);
        var blockedSubEnv = await blockedSubResp.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        blockedSubEnv!.Error!.Code.Should().Be(ApplicationErrorCodes.StationLicenseExpired);

        // 5. Verify new meter reading sync is BLOCKED, while pending offline Payment sync STILL SUCCEEDS
        using var empClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(empClient, "777555002", "FutureEmp@123");

        var blockedReadingSync = await empClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [new SyncReadingItem(Guid.NewGuid(), subscriberId, null, "DEV-FUT", 120m, ReadingStatus.Normal, null, null, DateTime.UtcNow)],
                Payments: []));
        blockedReadingSync.StatusCode.Should().Be(HttpStatusCode.Forbidden);

        var paymentReceiptUuid = Guid.NewGuid();
        var allowedPaymentSync = await empClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [],
                Payments: [new SyncPaymentItem(paymentReceiptUuid, "U9-F1-00001", subscriberId, "DEV-FUT", 4_000L, 1, DateTime.UtcNow)]));
        allowedPaymentSync.StatusCode.Should().Be(HttpStatusCode.OK);
        var paySyncEnv = await allowedPaymentSync.Content.ReadFromJsonAsync<ApiResponse<SyncPushResult>>(
            TestWebApplicationFactory.JsonOptions);
        paySyncEnv!.Data!.AcknowledgedPaymentUuids.Should().Contain(paymentReceiptUuid);

        // 6. Verify Admin Dashboard, Ledger, and Custody Settlement remain 100% accessible while Expired
        var dashResp = await adminClient.GetAsync("/api/v1/admin/dashboard");
        dashResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var dashEnv = await dashResp.Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(
            TestWebApplicationFactory.JsonOptions);
        dashEnv!.Data!.License!.Status.Should().Be(LicenseStatus.Expired);
        dashEnv.Data.TotalUnsettledCustodyAmount.Should().Be(4_000L);

        var ledgerResp = await adminClient.GetAsync($"/api/v1/subscribers/{subscriberId}/ledger");
        ledgerResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var settleResp = await adminClient.PostAsJsonAsync(
            "/api/v1/admin/custody/settle",
            new SettleEmployeeCustodyCommand(empUserId, "تصفية أثناء انتهاء الترخيص"));
        settleResp.StatusCode.Should().Be(HttpStatusCode.OK);

        // 7. SuperAdmin renews license -> full operations resume immediately
        var renewResp = await superClient.PutAsJsonAsync(
            $"/api/v1/super-admin/stations/{provisioned.StationId}/license",
            new UpdateStationLicenseRequest(DateTime.UtcNow.AddYears(1), Reactivate: true));
        renewResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var resumedReadingSync = await empClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [new SyncReadingItem(Guid.NewGuid(), subscriberId, null, "DEV-FUT", 125m, ReadingStatus.Normal, null, null, DateTime.UtcNow)],
                Payments: []));
        resumedReadingSync.StatusCode.Should().Be(HttpStatusCode.OK);
    }

    [Fact]
    public async Task RoleIsolation_ShouldPreventCrossAccessBetweenStationAdminAndSuperAdmin()
    {
        using var adminClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(adminClient, "777100001", "AdminA@123");

        var adminToSuper = await adminClient.GetAsync("/api/v1/super-admin/stations");
        adminToSuper.StatusCode.Should().Be(HttpStatusCode.Forbidden);

        using var superClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginSuperAdminAsync(superClient, "superadmin", "SuperAdmin@1234");

        var superToStation = await superClient.GetAsync("/api/v1/admin/dashboard");
        superToStation.StatusCode.Should().Be(HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task HealthProbesAndSecurityHeaders_ShouldReturnExpectedStatusAndHeaders()
    {
        using var client = _factory.CreateClient();

        var liveResp = await client.GetAsync("/api/v1/health/live");
        liveResp.StatusCode.Should().Be(HttpStatusCode.OK);
        liveResp.Headers.GetValues("X-Content-Type-Options").Should().Contain("nosniff");
        liveResp.Headers.GetValues("X-Frame-Options").Should().Contain("DENY");
        liveResp.Headers.GetValues("Referrer-Policy").Should().Contain("no-referrer");
        liveResp.Headers.Contains("Permissions-Policy").Should().BeTrue();

        var liveEnv = await liveResp.Content.ReadFromJsonAsync<ApiResponse<HealthStatusDto>>(
            TestWebApplicationFactory.JsonOptions);
        liveEnv!.Success.Should().BeTrue();
        liveEnv.Data!.Status.Should().Be("Alive");

        var readyResp = await client.GetAsync("/api/v1/health/ready");
        readyResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var readyEnv = await readyResp.Content.ReadFromJsonAsync<ApiResponse<HealthStatusDto>>(
            TestWebApplicationFactory.JsonOptions);
        readyEnv!.Success.Should().BeTrue();
        readyEnv.Data!.Status.Should().Be("Ready");
    }

    [Fact]
    public void ProductionSecurityValidator_ShouldRejectWeakKeyOrLocalDbInProductionAndAcceptStrongConfig()
    {
        static IConfiguration BuildConfig(string? jwtKey, string? connStr) =>
            new ConfigurationBuilder()
                .AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["Jwt:SigningKey"] = jwtKey,
                    ["ConnectionStrings:DefaultConnection"] = connStr
                })
                .Build();

        // Rejects dev placeholder key in Production
        var weakKeyAct = () => ProductionSecurityValidator.Validate(
            BuildConfig("Dev_Secret_Key_That_Is_Over_32_Characters_Long!", "Server=sql-prod;Database=PowerStation;User Id=sa;Password=Strong!;"),
            "Production");
        weakKeyAct.Should().Throw<InvalidOperationException>();

        // Rejects LocalDB in Production
        var localDbAct = () => ProductionSecurityValidator.Validate(
            BuildConfig("K9#mP2$vL8@nQ5*rT1!wX4&zB7^cF0%jH3+sD6", "Server=(localdb)\\MSSQLLocalDB;Database=PowerStation;Trusted_Connection=True;"),
            "Production");
        localDbAct.Should().Throw<InvalidOperationException>();

        // Accepts strong key + real SQL Server in Production
        var validAct = () => ProductionSecurityValidator.Validate(
            BuildConfig("K9#mP2$vL8@nQ5*rT1!wX4&zB7^cF0%jH3+sD6", "Server=10.0.0.5,1433;Database=PowerStation;User Id=ps_app;Password=StrongPassword!;Encrypt=True;"),
            "Production");
        validAct.Should().NotThrow();

        // Skips strict checks in Development & Testing
        var devAct = () => ProductionSecurityValidator.Validate(
            BuildConfig("DevShort", "Server=(localdb)\\MSSQLLocalDB;Database=PowerStation;"),
            "Development");
        devAct.Should().NotThrow();
    }

    [Fact]
    public async Task SuperAdminToggleStatus_ShouldSuspendAndReactivateStationCleanly()
    {
        using var superClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginSuperAdminAsync(superClient, "superadmin", "SuperAdmin@1234");

        // Suspend Station B
        var suspendResp = await superClient.PatchAsJsonAsync(
            $"/api/v1/super-admin/stations/{_factory.Seeded.StationBId}/status",
            new ToggleStationStatusRequest(IsActive: false));
        suspendResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var suspendEnv = await suspendResp.Content.ReadFromJsonAsync<ApiResponse<LicenseSummaryDto>>(
            TestWebApplicationFactory.JsonOptions);
        suspendEnv!.Data!.Status.Should().Be(LicenseStatus.Suspended);

        // Station B Admin can still log in and view Dashboard (showing Suspended),
        // while creating a new subscriber is blocked with STATION_SUSPENDED
        using var adminBClient = _factory.CreateClient();
        var adminBAuth = await TestWebApplicationFactory.LoginAsync(adminBClient, "777200001", "AdminB@123");
        adminBAuth.License!.Status.Should().Be(LicenseStatus.Suspended);

        var blockedCreate = await adminBClient.PostAsJsonAsync(
            "/api/v1/subscribers",
            new CreateSubscriberCommand(1, 1, 99, "مشترك أثناء التعليق", "772999888", "MB-SUSP-1", 0m, 0L));
        blockedCreate.StatusCode.Should().Be(HttpStatusCode.Forbidden);
        var blockedEnv = await blockedCreate.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        blockedEnv!.Error!.Code.Should().Be(ApplicationErrorCodes.StationSuspended);

        // Reactivate Station B
        var reactivateResp = await superClient.PatchAsJsonAsync(
            $"/api/v1/super-admin/stations/{_factory.Seeded.StationBId}/status",
            new ToggleStationStatusRequest(IsActive: true));
        reactivateResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var reactivateEnv = await reactivateResp.Content.ReadFromJsonAsync<ApiResponse<LicenseSummaryDto>>(
            TestWebApplicationFactory.JsonOptions);
        reactivateEnv!.Data!.Status.Should().Be(LicenseStatus.Active);
    }

    [Fact]
    public async Task SuperAdminLogin_WithInvalidCredentials_ShouldReturn401ArabicEnvelope()
    {
        using var client = _factory.CreateClient();
        var resp = await client.PostAsJsonAsync(
            "/api/v1/super-admin/auth/login",
            new SuperAdminLoginCommand("superadmin", "WrongPassword!"));

        resp.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
        var env = await resp.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        env!.Success.Should().BeFalse();
        env.Error!.Code.Should().Be(ApplicationErrorCodes.InvalidCredentials);
        env.Error.Message.Should().NotBeNullOrWhiteSpace();
    }
}
