using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed record SuperAdminLoginCommand(string Username, string Password);

public sealed record SuperAdminAuthResponse(
    string AccessToken,
    DateTime AccessTokenExpiresAtUtc,
    long AdminId,
    string FullName,
    string Username);

public sealed record ProvisionStationCommand(
    string StationName,
    string StationPhone,
    string Address,
    long DefaultKwhPrice,
    long WeeklyFixedFee,
    long MinimumCharge,
    long DisconnectionThreshold,
    int MaxOverdueWeeks,
    DateTime LicenseExpiresAtUtc,
    string AdminFullName,
    string AdminPhone,
    string AdminPassword,
    string? InitialZoneName = null,
    string? InitialCycleName = null);

public sealed record ProvisionStationResultDto(
    long StationId,
    string StationName,
    long AdminUserId,
    string AdminPhone,
    long DefaultPlanId,
    long InitialZoneId,
    long InitialBillingCycleId,
    LicenseStatus LicenseStatus,
    DateTime LicenseExpiresAtUtc,
    bool IsPerpetual);

public sealed record StationOverviewDto(
    long StationId,
    string Name,
    string Phone,
    string Address,
    bool IsActive,
    LicenseStatus LicenseStatus,
    DateTime LicenseExpiresAtUtc,
    int DaysRemaining,
    bool IsPerpetual,
    int ActiveSubscribersCount,
    int EmployeesCount,
    DateTime? LastStationSyncUtc,
    DateTime CreatedAtUtc);

public sealed record UpdateStationLicenseCommand(
    long StationId,
    DateTime NewLicenseExpiresAtUtc,
    bool Reactivate = true);

public sealed record ToggleStationStatusCommand(
    long StationId,
    bool IsActive);
