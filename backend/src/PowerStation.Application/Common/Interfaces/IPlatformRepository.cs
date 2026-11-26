using PowerStation.Domain.Entities;

namespace PowerStation.Application.Common.Interfaces;

public sealed record StationOverviewRow(
    long StationId,
    string Name,
    string Phone,
    string Address,
    bool IsActive,
    DateTime LicenseExpiresAtUtc,
    DateTime CreatedAtUtc,
    int ActiveSubscribersCount,
    int EmployeesCount,
    DateTime? LastStationSyncUtc);

public interface IPlatformRepository
{
    Task<PlatformAdministrator?> GetAdministratorByUsernameAsync(string normalizedUsername, CancellationToken ct = default);
    Task<PlatformAdministrator?> GetAdministratorByIdAsync(long id, CancellationToken ct = default);
    Task<bool> AnyAdministratorExistsAsync(CancellationToken ct = default);
    Task AddAdministratorAsync(PlatformAdministrator administrator, CancellationToken ct = default);

    Task<IReadOnlyList<StationOverviewRow>> GetAllStationsOverviewAsync(CancellationToken ct = default);
    Task<Station?> GetStationByIdAsync(long stationId, CancellationToken ct = default);
    Task<bool> ExistsUserPhoneInAnyStationAsync(string normalizedPhone, CancellationToken ct = default);

    Task AddStationAsync(Station station, CancellationToken ct = default);
    Task AddUserAsync(User user, CancellationToken ct = default);
    Task AddSubscriptionPlanAsync(SubscriptionPlan plan, CancellationToken ct = default);
    Task AddZoneAsync(Zone zone, CancellationToken ct = default);
    Task AddBillingCycleAsync(BillingCycle cycle, CancellationToken ct = default);
}
