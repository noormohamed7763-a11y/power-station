using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Admin;

public sealed class UpdateStationSettingsHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IStationRepository _stationRepository;
    private readonly IUnitOfWork _unitOfWork;

    public UpdateStationSettingsHandler(
        ICurrentTenantProvider tenantProvider,
        IStationRepository stationRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _stationRepository = stationRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result> HandleAsync(UpdateStationSettingsCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "تحديث إعدادات المحطة متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "المحطة غير موجودة.");
        }

        try
        {
            station.UpdateBillingDefaults(
                command.DefaultKwhPrice,
                command.WeeklyFixedFee,
                command.MinimumCharge);

            station.ConfigureDisconnectionCriteria(
                command.DisconnectionThreshold,
                command.MaxOverdueWeeks);

            station.ConfigureOfflineCaps(
                command.MaxOfflineCashLimit,
                command.MaxOfflineHoursLimit);

            await _unitOfWork.SaveChangesAsync(ct);
            return Result.Success();
        }
        catch (DomainException ex)
        {
            return Result.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
