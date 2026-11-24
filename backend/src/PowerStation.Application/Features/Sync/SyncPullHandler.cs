using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Features.Sync;

public sealed class SyncPullHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUserRepository _userRepository;
    private readonly IStationRepository _stationRepository;
    private readonly IBillingCycleRepository _billingCycleRepository;
    private readonly IZoneRepository _zoneRepository;
    private readonly ISubscriptionPlanRepository _subscriptionPlanRepository;
    private readonly ISubscriberRepository _subscriberRepository;

    public SyncPullHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IUserRepository userRepository,
        IStationRepository stationRepository,
        IBillingCycleRepository billingCycleRepository,
        IZoneRepository zoneRepository,
        ISubscriptionPlanRepository subscriptionPlanRepository,
        ISubscriberRepository subscriberRepository)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _userRepository = userRepository;
        _stationRepository = stationRepository;
        _billingCycleRepository = billingCycleRepository;
        _zoneRepository = zoneRepository;
        _subscriptionPlanRepository = subscriptionPlanRepository;
        _subscriberRepository = subscriberRepository;
    }

    public async Task<Result<SyncPullResult>> HandleAsync(SyncPullQuery query, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(query);
        DateTime now = _dateTimeProvider.UtcNow;

        var user = await _userRepository.GetByIdAsync(_tenantProvider.UserId, ct);
        if (user is null || !user.IsActive)
        {
            return Result<SyncPullResult>.Failure(ApplicationErrorCodes.UserInactive, "حساب المستخدم غير نشط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result<SyncPullResult>.Failure(ApplicationErrorCodes.StationInactive, "المحطة غير نشطة.");
        }

        if (!station.IsLicenseUsable(now))
        {
            return Result<SyncPullResult>.Failure(
                ApplicationErrorCodes.StationLicenseExpired,
                "انتهت صلاحية ترخيص المحطة وفترة السماح.");
        }

        var activeCycle = await _billingCycleRepository.GetOpenCycleAsync(station.Id, ct);
        var zones = await _zoneRepository.GetAllByStationAsync(station.Id, ct);
        var plans = await _subscriptionPlanRepository.GetAllByStationAsync(station.Id, ct);
        var subscribers = await _subscriberRepository.GetUpdatedSinceAsync(station.Id, query.SinceUtc, ct);

        var zoneDtos = new List<ZoneSyncDto>(zones.Count);
        foreach (var z in zones)
        {
            zoneDtos.Add(new ZoneSyncDto(z.Id, z.Name, z.SortOrder));
        }

        var planDtos = new List<SubscriptionPlanSyncDto>(plans.Count);
        foreach (var p in plans)
        {
            planDtos.Add(new SubscriptionPlanSyncDto(
                p.Id, p.Name, p.PlanType, p.CustomKwhPrice, p.FixedWeeklyAmount,
                p.WeeklyFixedFee, p.MinimumCharge, p.DiscountAmount, p.IsDefault, p.IsActive));
        }

        var subscriberDtos = new List<SubscriberSyncDto>(subscribers.Count);
        foreach (var s in subscribers)
        {
            subscriberDtos.Add(new SubscriberSyncDto(
                s.Id, s.ZoneId, s.SubscriptionPlanId, s.RouteSequence, s.FullName, s.NormalizedName,
                s.Phone, s.MeterNumber, s.LastMeterReading, s.CachedBalance, s.ServiceStatus, s.UpdatedAt,
                s.PreviousPhone, s.PhoneUpdatedAtUtc));
        }

        var result = new SyncPullResult(
            Station: new StationSettingsSyncDto(
                station.Id, station.Name, station.Phone, station.DefaultKwhPrice, station.WeeklyFixedFee,
                station.MinimumCharge, station.DisconnectionThreshold, station.MaxOverdueWeeks,
                station.MaxOfflineCashLimit, station.MaxOfflineHoursLimit),
            ActiveBillingCycle: activeCycle is null
                ? null
                : new BillingCycleSyncDto(activeCycle.Id, activeCycle.CycleName, activeCycle.LockedKwhPrice, activeCycle.StartedAt),
            Zones: zoneDtos,
            SubscriptionPlans: planDtos,
            Subscribers: subscriberDtos,
            ServerTimeUtc: now);

        return Result<SyncPullResult>.Success(result);
    }
}
