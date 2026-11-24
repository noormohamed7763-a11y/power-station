using Microsoft.EntityFrameworkCore;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Domain.Entities;

namespace PowerStation.Infrastructure.Persistence.Repositories;

public sealed class StationRepository : IStationRepository
{
    private readonly AppDbContext _db;

    public StationRepository(AppDbContext db) => _db = db;

    public Task<Station?> GetByIdAsync(long stationId, CancellationToken ct = default) =>
        _db.Stations.FirstOrDefaultAsync(s => s.Id == stationId, ct);
}

public sealed class UserRepository : IUserRepository
{
    private readonly AppDbContext _db;
    private readonly ICurrentTenantProvider _tenantProvider;

    public UserRepository(AppDbContext db, ICurrentTenantProvider tenantProvider)
    {
        _db = db;
        _tenantProvider = tenantProvider;
    }

    public Task<User?> GetByIdAsync(long userId, CancellationToken ct = default)
    {
        // Unauthenticated RefreshToken flow has no JWT yet; authenticated requests always use the global tenant filter.
        IQueryable<User> query = _tenantProvider.IsAuthenticated
            ? _db.Users
            : _db.Users.IgnoreQueryFilters();

        return query.FirstOrDefaultAsync(u => u.Id == userId, ct);
    }

    public Task<User?> GetByPhoneAsync(string normalizedPhone, CancellationToken ct = default) =>
        // Explicitly unauthenticated Login flow: phone lookup occurs before JWT tenant context exists.
        _db.Users.IgnoreQueryFilters()
            .FirstOrDefaultAsync(u => u.Phone == normalizedPhone, ct);

    public async Task<IReadOnlyList<User>> GetAllByStationAsync(long stationId, CancellationToken ct = default) =>
        await _db.Users
            .AsNoTracking()
            .Where(u => u.StationId == stationId)
            .OrderBy(u => u.Id)
            .ToListAsync(ct);

    public Task<bool> ExistsByPhoneAsync(long stationId, string normalizedPhone, CancellationToken ct = default) =>
        _db.Users.AnyAsync(u => u.StationId == stationId && u.Phone == normalizedPhone, ct);

    public Task AddAsync(User user, CancellationToken ct = default) =>
        _db.Users.AddAsync(user, ct).AsTask();
}

public sealed class SubscriptionPlanRepository : ISubscriptionPlanRepository
{
    private readonly AppDbContext _db;

    public SubscriptionPlanRepository(AppDbContext db) => _db = db;

    public Task<SubscriptionPlan?> GetByIdAsync(long planId, CancellationToken ct = default) =>
        _db.SubscriptionPlans.FirstOrDefaultAsync(p => p.Id == planId, ct);

    public async Task<IReadOnlyList<SubscriptionPlan>> GetAllByStationAsync(long stationId, CancellationToken ct = default) =>
        await _db.SubscriptionPlans
            .AsNoTracking()
            .Where(p => p.StationId == stationId)
            .OrderBy(p => p.Id)
            .ToListAsync(ct);

    public Task AddAsync(SubscriptionPlan plan, CancellationToken ct = default) =>
        _db.SubscriptionPlans.AddAsync(plan, ct).AsTask();
}

public sealed class ZoneRepository : IZoneRepository
{
    private readonly AppDbContext _db;

    public ZoneRepository(AppDbContext db) => _db = db;

    public Task<Zone?> GetByIdAsync(long zoneId, CancellationToken ct = default) =>
        _db.Zones.FirstOrDefaultAsync(z => z.Id == zoneId, ct);

    public async Task<IReadOnlyList<Zone>> GetAllByStationAsync(long stationId, CancellationToken ct = default) =>
        await _db.Zones
            .AsNoTracking()
            .Where(z => z.StationId == stationId)
            .OrderBy(z => z.SortOrder)
            .ThenBy(z => z.Id)
            .ToListAsync(ct);

    public Task AddAsync(Zone zone, CancellationToken ct = default) =>
        _db.Zones.AddAsync(zone, ct).AsTask();
}

public sealed class SubscriberRepository : ISubscriberRepository
{
    private readonly AppDbContext _db;

    public SubscriberRepository(AppDbContext db) => _db = db;

    public Task<Subscriber?> GetByIdAsync(long subscriberId, CancellationToken ct = default) =>
        _db.Subscribers.FirstOrDefaultAsync(s => s.Id == subscriberId, ct);

    public Task<bool> ExistsByMeterNumberAsync(long stationId, string meterNumber, CancellationToken ct = default) =>
        _db.Subscribers.AnyAsync(s => s.StationId == stationId && s.MeterNumber == meterNumber, ct);

    public async Task<IReadOnlyList<Subscriber>> GetUpdatedSinceAsync(
        long stationId,
        DateTime? sinceUtc,
        CancellationToken ct = default)
    {
        IQueryable<Subscriber> query = _db.Subscribers
            .AsNoTracking()
            .Where(s => s.StationId == stationId);
        if (sinceUtc.HasValue)
        {
            query = query.Where(s => s.UpdatedAt >= sinceUtc.Value);
        }

        return await query
            .OrderBy(s => s.ZoneId)
            .ThenBy(s => s.RouteSequence)
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<Subscriber>> GetAllByStationAsync(long stationId, CancellationToken ct = default) =>
        await _db.Subscribers
            .AsNoTracking()
            .Where(s => s.StationId == stationId)
            .OrderBy(s => s.ZoneId)
            .ThenBy(s => s.RouteSequence)
            .ToListAsync(ct);

    public Task AddAsync(Subscriber subscriber, CancellationToken ct = default) =>
        _db.Subscribers.AddAsync(subscriber, ct).AsTask();
}

public sealed class BillingCycleRepository : IBillingCycleRepository
{
    private readonly AppDbContext _db;

    public BillingCycleRepository(AppDbContext db) => _db = db;

    public Task<BillingCycle?> GetByIdAsync(long billingCycleId, CancellationToken ct = default) =>
        _db.BillingCycles.FirstOrDefaultAsync(c => c.Id == billingCycleId, ct);

    public Task<BillingCycle?> GetOpenCycleAsync(long stationId, CancellationToken ct = default) =>
        _db.BillingCycles
            .Where(c => c.StationId == stationId && !c.IsClosed)
            .OrderByDescending(c => c.StartedAt)
            .FirstOrDefaultAsync(ct);

    public Task AddAsync(BillingCycle billingCycle, CancellationToken ct = default) =>
        _db.BillingCycles.AddAsync(billingCycle, ct).AsTask();
}
