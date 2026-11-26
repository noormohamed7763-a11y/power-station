using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class StationTests
{
    private static readonly DateTime LicenseExpiryUtc = new(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc);

    private static Station CreateStation(
        long disconnectionThreshold = 30_000L,
        int maxOverdueWeeks = 3,
        long? maxOfflineCashLimit = null,
        int? maxOfflineHoursLimit = null) =>
        Station.Create(
            name: "محطة الأمل التجارية",
            phone: "777000111",
            address: "صنعاء - شارع الستين",
            defaultKwhPrice: 450L,
            weeklyFixedFee: 500L,
            minimumCharge: 1_500L,
            disconnectionThreshold: disconnectionThreshold,
            maxOverdueWeeks: maxOverdueWeeks,
            maxOfflineCashLimit: maxOfflineCashLimit,
            maxOfflineHoursLimit: maxOfflineHoursLimit,
            licenseExpiresAtUtc: LicenseExpiryUtc,
            createdAtUtc: LicenseExpiryUtc.AddMonths(-1));

    [Fact]
    public void EvaluateLicense_ShouldHonorSevenDayGracePeriodThenExpire()
    {
        var station = CreateStation();

        // On expiry boundary -> Active
        station.EvaluateLicense(LicenseExpiryUtc).Should().Be(LicenseStatus.Active);
        station.IsLicenseUsable(LicenseExpiryUtc).Should().BeTrue();

        // Inside 7-day grace period -> GracePeriod (still usable)
        var dayThreeAfterExpiry = LicenseExpiryUtc.AddDays(3);
        station.EvaluateLicense(dayThreeAfterExpiry).Should().Be(LicenseStatus.GracePeriod);
        station.IsLicenseUsable(dayThreeAfterExpiry).Should().BeTrue();

        var exactEndOfGrace = LicenseExpiryUtc.AddDays(Station.LicenseGracePeriodDays);
        station.EvaluateLicense(exactEndOfGrace).Should().Be(LicenseStatus.GracePeriod);
        station.IsLicenseUsable(exactEndOfGrace).Should().BeTrue();

        // Past 7-day grace period -> Expired (not usable)
        var afterGrace = exactEndOfGrace.AddSeconds(1);
        station.EvaluateLicense(afterGrace).Should().Be(LicenseStatus.Expired);
        station.IsLicenseUsable(afterGrace).Should().BeFalse();
        station.CanAcceptNewOperations(afterGrace).Should().BeFalse();

        // Suspend overrides active date -> Suspended
        station.Suspend();
        station.EvaluateLicenseStatus(LicenseExpiryUtc.AddDays(-5)).Should().Be(LicenseStatus.Suspended);
        station.CanAcceptNewOperations(LicenseExpiryUtc.AddDays(-5)).Should().BeFalse();

        // RenewLicense with reactivate: true restores Active status & supports perpetual dates
        var perpetualDate = new DateTime(2099, 12, 31, 0, 0, 0, DateTimeKind.Utc);
        station.RenewLicense(perpetualDate, reactivate: true);
        station.IsActive.Should().BeTrue();
        station.IsPerpetualLicense.Should().BeTrue();
        station.EvaluateLicenseStatus(afterGrace).Should().Be(LicenseStatus.Active);
        station.CanAcceptNewOperations(afterGrace).Should().BeTrue();
    }

    [Fact]
    public void PlatformAdministrator_ShouldNormalizeUsernameAndTrackLifecycle()
    {
        var now = new DateTime(2026, 11, 26, 10, 0, 0, DateTimeKind.Utc);
        var admin = PlatformAdministrator.Create("مدير المنصة", "  SuperAdmin  ", "hashed_pw", now);

        admin.Username.Should().Be("superadmin");
        admin.IsActive.Should().BeTrue();
        admin.LastLoginAtUtc.Should().BeNull();

        admin.RecordLogin(now.AddMinutes(5));
        admin.LastLoginAtUtc.Should().Be(now.AddMinutes(5));

        admin.Deactivate();
        admin.IsActive.Should().BeFalse();

        admin.Activate();
        admin.IsActive.Should().BeTrue();
    }

    [Fact]
    public void OfflineCaps_ShouldSupportEnablingDisablingAndThresholdChecks()
    {
        var station = CreateStation(maxOfflineCashLimit: null, maxOfflineHoursLimit: null);

        // Disabled by default when null
        station.IsOfflineCashCapExceeded(1_000_000L).Should().BeFalse();
        station.IsOfflineHoursCapExceeded(72.0).Should().BeFalse();

        // Enable both caps
        station.ConfigureOfflineCaps(maxOfflineCashLimit: 200_000L, maxOfflineHoursLimit: 12);

        station.IsOfflineCashCapExceeded(199_999L).Should().BeFalse();
        station.IsOfflineCashCapExceeded(200_000L).Should().BeTrue();
        station.IsOfflineHoursCapExceeded(11.9).Should().BeFalse();
        station.IsOfflineHoursCapExceeded(12.0).Should().BeTrue();

        // Disable cash cap while keeping hours cap active
        station.ConfigureOfflineCaps(maxOfflineCashLimit: null, maxOfflineHoursLimit: 24);
        station.IsOfflineCashCapExceeded(500_000L).Should().BeFalse();
        station.IsOfflineHoursCapExceeded(24.0).Should().BeTrue();

        // Reject non-positive values when enabled
        var invalidAct = () => station.ConfigureOfflineCaps(maxOfflineCashLimit: 0L, maxOfflineHoursLimit: null);
        invalidAct.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.InvalidOfflineCapConfiguration);
    }

    [Fact]
    public void ShouldDisconnect_ShouldEnforceDualCriteriaOnlyForActiveSubscribers()
    {
        var station = CreateStation(disconnectionThreshold: 30_000L, maxOverdueWeeks: 3);

        // Below both criteria -> do not disconnect
        station.ShouldDisconnect(cachedBalance: 29_999L, unpaidOverdueWeeks: 2, ServiceStatus.Active).Should().BeFalse();

        // Meets debt threshold only -> disconnect
        station.ShouldDisconnect(cachedBalance: 30_000L, unpaidOverdueWeeks: 1, ServiceStatus.Active).Should().BeTrue();

        // Meets overdue weeks only -> disconnect
        station.ShouldDisconnect(cachedBalance: 5_000L, unpaidOverdueWeeks: 3, ServiceStatus.Active).Should().BeTrue();

        // Already disconnected -> false
        station.ShouldDisconnect(cachedBalance: 50_000L, unpaidOverdueWeeks: 5, ServiceStatus.Disconnected).Should().BeFalse();
    }
}
