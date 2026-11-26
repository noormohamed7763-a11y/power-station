using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed class UpdateStationLicenseHandler
{
    private readonly IPlatformRepository _platformRepository;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUnitOfWork _unitOfWork;

    public UpdateStationLicenseHandler(
        IPlatformRepository platformRepository,
        IDateTimeProvider dateTimeProvider,
        IUnitOfWork unitOfWork)
    {
        _platformRepository = platformRepository;
        _dateTimeProvider = dateTimeProvider;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<LicenseSummaryDto>> HandleAsync(
        UpdateStationLicenseCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        var station = await _platformRepository.GetStationByIdAsync(command.StationId, ct);
        if (station is null)
        {
            return Result<LicenseSummaryDto>.Failure(ApplicationErrorCodes.NotFound, "المحطة غير موجودة.");
        }

        try
        {
            DateTime expiryUtc = DateTime.SpecifyKind(command.NewLicenseExpiresAtUtc, DateTimeKind.Utc);
            station.RenewLicense(expiryUtc, command.Reactivate);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<LicenseSummaryDto>.Success(
                LicenseSummaryBuilder.Build(station, _dateTimeProvider.UtcNow));
        }
        catch (DomainException ex)
        {
            return Result<LicenseSummaryDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
