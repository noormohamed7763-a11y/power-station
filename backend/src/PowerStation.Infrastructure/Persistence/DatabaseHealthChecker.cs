using PowerStation.Application.Common.Interfaces;

namespace PowerStation.Infrastructure.Persistence;

public sealed class DatabaseHealthChecker : IDatabaseHealthChecker
{
    private readonly AppDbContext _db;

    public DatabaseHealthChecker(AppDbContext db) => _db = db;

    public Task<bool> CanConnectAsync(CancellationToken ct = default) =>
        _db.Database.CanConnectAsync(ct);
}
