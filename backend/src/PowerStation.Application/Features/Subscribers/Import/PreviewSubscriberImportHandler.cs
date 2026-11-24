using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Subscribers.Import;

public sealed class PreviewSubscriberImportHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly ISubscriberImportFileParser _fileParser;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IZoneRepository _zoneRepository;
    private readonly ISubscriptionPlanRepository _subscriptionPlanRepository;

    public PreviewSubscriberImportHandler(
        ICurrentTenantProvider tenantProvider,
        ISubscriberImportFileParser fileParser,
        ISubscriberRepository subscriberRepository,
        IZoneRepository zoneRepository,
        ISubscriptionPlanRepository subscriptionPlanRepository)
    {
        _tenantProvider = tenantProvider;
        _fileParser = fileParser;
        _subscriberRepository = subscriberRepository;
        _zoneRepository = zoneRepository;
        _subscriptionPlanRepository = subscriptionPlanRepository;
    }

    public async Task<Result<SubscriberImportPreviewDto>> HandleAsync(
        Stream fileStream,
        string fileName,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(fileStream);

        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<SubscriberImportPreviewDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "معاينة استيراد المشتركين متاحة للمدير فقط.");
        }

        var parsedResult = await _fileParser.ParseAsync(fileStream, fileName, ct);
        if (parsedResult.IsFailure)
        {
            return Result<SubscriberImportPreviewDto>.Failure(parsedResult.Error!);
        }

        long stationId = _tenantProvider.StationId;
        var existingSubscribers = await _subscriberRepository.GetAllByStationAsync(stationId, ct);
        var existingZones = await _zoneRepository.GetAllByStationAsync(stationId, ct);
        var plans = await _subscriptionPlanRepository.GetAllByStationAsync(stationId, ct);

        var summary = SubscriberImportValidator.ValidateRows(
            parsedResult.Value!,
            existingSubscribers,
            existingZones,
            plans);

        return Result<SubscriberImportPreviewDto>.Success(summary.Preview);
    }
}
