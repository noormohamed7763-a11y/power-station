using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed class ToggleStationStatusHandler
{
    private readonly IPlatformRepository _platformRepository;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUnitOfWork _unitOfWork;

    public ToggleStationStatusHandler(
        IPlatformRepository platformRepository,
        IDateTimeProvider dateTimeProvider,
        IUnitOfWork unitOfWork)
    {
        _platformRepository = platformRepository;
        _dateTimeProvider = dateTimeProvider;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<LicenseSummaryDto>> HandleAsync(
        ToggleStationStatusCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        var station = await _platformRepository.GetStationByIdAsync(command.StationId, ct);
        if (station is null)
        {
            return Result<LicenseSummaryDto>.Failure(ApplicationErrorCodes.NotFound, "المحطة غير موجودة.");
        }

        if (command.IsActive)
        {
            station.Reactivate();
        }
        else
        {
            station.Suspend();
        }

        await _unitOfWork.SaveChangesAsync(ct);

        return Result<LicenseSummaryDto>.Success(
            LicenseSummaryBuilder.Build(station, _dateTimeProvider.UtcNow));
    }
}
