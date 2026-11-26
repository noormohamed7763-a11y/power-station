using Microsoft.EntityFrameworkCore;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Infrastructure.Persistence.Repositories;

public sealed class PlatformRepository : IPlatformRepository
{
    private readonly AppDbContext _db;

    public PlatformRepository(AppDbContext db)
    {
        _db = db;
    }

    public Task<PlatformAdministrator?> GetAdministratorByUsernameAsync(
        string normalizedUsername,
        CancellationToken ct = default) =>
        _db.PlatformAdministrators
            .FirstOrDefaultAsync(a => a.Username == normalizedUsername, ct);

    public Task<PlatformAdministrator?> GetAdministratorByIdAsync(
        long id,
        CancellationToken ct = default) =>
        _db.PlatformAdministrators
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.Id == id, ct);

    public Task<bool> AnyAdministratorExistsAsync(CancellationToken ct = default) =>
        _db.PlatformAdministrators.AsNoTracking().AnyAsync(ct);

    public async Task AddAdministratorAsync(PlatformAdministrator administrator, CancellationToken ct = default) =>
        await _db.PlatformAdministrators.AddAsync(administrator, ct);

    public async Task<IReadOnlyList<StationOverviewRow>> GetAllStationsOverviewAsync(CancellationToken ct = default)
    {
        var stations = await _db.Stations
            .IgnoreQueryFilters()
            .AsNoTracking()
            .OrderBy(s => s.Id)
            .ToListAsync(ct);

        var subscriberCounts = await _db.Subscribers
            .IgnoreQueryFilters()
            .AsNoTracking()
            .Where(s => s.ServiceStatus == ServiceStatus.Active)
            .GroupBy(s => s.StationId)
            .Select(g => new { StationId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.StationId, x => x.Count, ct);

        var userStats = await _db.Users
            .IgnoreQueryFilters()
            .AsNoTracking()
            .GroupBy(u => u.StationId)
            .Select(g => new
            {
                StationId = g.Key,
                EmployeesCount = g.Count(u => u.Role == UserRole.Employee),
                LastSyncUtc = g.Max(u => u.LastSyncAt)
            })
            .ToDictionaryAsync(x => x.StationId, ct);

        var rows = new List<StationOverviewRow>(stations.Count);
        foreach (var s in stations)
        {
            subscriberCounts.TryGetValue(s.Id, out int activeSubs);
            userStats.TryGetValue(s.Id, out var uStat);

            rows.Add(new StationOverviewRow(
                s.Id,
                s.Name,
                s.Phone,
                s.Address,
                s.IsActive,
                s.LicenseExpiresAt,
                s.CreatedAt,
                activeSubs,
                uStat?.EmployeesCount ?? 0,
                uStat?.LastSyncUtc));
        }

        return rows;
    }

    public Task<Station?> GetStationByIdAsync(long stationId, CancellationToken ct = default) =>
        _db.Stations
            .IgnoreQueryFilters()
            .FirstOrDefaultAsync(s => s.Id == stationId, ct);

    public Task<bool> ExistsUserPhoneInAnyStationAsync(string normalizedPhone, CancellationToken ct = default) =>
        _db.Users
            .IgnoreQueryFilters()
            .AsNoTracking()
            .AnyAsync(u => u.Phone == normalizedPhone, ct);

    public async Task AddStationAsync(Station station, CancellationToken ct = default) =>
        await _db.Stations.AddAsync(station, ct);

    public async Task AddUserAsync(User user, CancellationToken ct = default) =>
        await _db.Users.AddAsync(user, ct);

    public async Task AddSubscriptionPlanAsync(SubscriptionPlan plan, CancellationToken ct = default) =>
        await _db.SubscriptionPlans.AddAsync(plan, ct);

    public async Task AddZoneAsync(Zone zone, CancellationToken ct = default) =>
        await _db.Zones.AddAsync(zone, ct);

    public async Task AddBillingCycleAsync(BillingCycle cycle, CancellationToken ct = default) =>
        await _db.BillingCycles.AddAsync(cycle, ct);
}
