using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed class ListStationsOverviewHandler
{
    private readonly IPlatformRepository _platformRepository;
    private readonly IDateTimeProvider _dateTimeProvider;

    public ListStationsOverviewHandler(
        IPlatformRepository platformRepository,
        IDateTimeProvider dateTimeProvider)
    {
        _platformRepository = platformRepository;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task<Result<IReadOnlyList<StationOverviewDto>>> HandleAsync(CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;
        var rows = await _platformRepository.GetAllStationsOverviewAsync(ct);

        var dtos = new List<StationOverviewDto>(rows.Count);
        foreach (var row in rows)
        {
            LicenseStatus status = EvaluateStatus(row.IsActive, row.LicenseExpiresAtUtc, now);
            int daysRemaining = ComputeDaysRemaining(status, row.LicenseExpiresAtUtc, now);
            bool isPerpetual = row.LicenseExpiresAtUtc.Year >= Station.PerpetualLicenseYearThreshold;

            dtos.Add(new StationOverviewDto(
                row.StationId,
                row.Name,
                row.Phone,
                row.Address,
                row.IsActive,
                status,
                row.LicenseExpiresAtUtc,
                daysRemaining,
                isPerpetual,
                row.ActiveSubscribersCount,
                row.EmployeesCount,
                row.LastStationSyncUtc,
                row.CreatedAtUtc));
        }

        return Result<IReadOnlyList<StationOverviewDto>>.Success(dtos);
    }

    private static LicenseStatus EvaluateStatus(bool isActive, DateTime expiresAtUtc, DateTime now)
    {
        if (!isActive)
        {
            return LicenseStatus.Suspended;
        }

        if (now <= expiresAtUtc)
        {
            return LicenseStatus.Active;
        }

        if (now <= expiresAtUtc.AddDays(Station.LicenseGracePeriodDays))
        {
            return LicenseStatus.GracePeriod;
        }

        return LicenseStatus.Expired;
    }

    private static int ComputeDaysRemaining(LicenseStatus status, DateTime expiresAtUtc, DateTime now) =>
        status switch
        {
            LicenseStatus.Active => Math.Max(0, (int)Math.Ceiling((expiresAtUtc - now).TotalDays)),
            LicenseStatus.GracePeriod => Math.Max(0, (int)Math.Ceiling((expiresAtUtc.AddDays(Station.LicenseGracePeriodDays) - now).TotalDays)),
            _ => 0
        };
}
