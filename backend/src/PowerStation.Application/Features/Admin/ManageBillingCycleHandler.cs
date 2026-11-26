using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Admin;

public sealed class ManageBillingCycleHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IBillingCycleRepository _billingCycleRepository;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IStationRepository? _stationRepository;

    public ManageBillingCycleHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IBillingCycleRepository billingCycleRepository,
        IUnitOfWork unitOfWork,
        IStationRepository? stationRepository = null)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _billingCycleRepository = billingCycleRepository;
        _unitOfWork = unitOfWork;
        _stationRepository = stationRepository;
    }

    public async Task<Result<long>> OpenAsync(OpenBillingCycleCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<long>.Failure(
                ApplicationErrorCodes.Forbidden,
                "فتح دورة فوترة متاح للمدير فقط.");
        }

        if (_stationRepository is not null)
        {
            var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
            var licenseError = LicenseGuard.CheckNewOperations(station, _dateTimeProvider.UtcNow);
            if (licenseError is not null)
            {
                return Result<long>.Failure(licenseError);
            }
        }

        var existingOpen = await _billingCycleRepository.GetOpenCycleAsync(_tenantProvider.StationId, ct);
        if (existingOpen is not null)
        {
            return Result<long>.Failure(
                ApplicationErrorCodes.DuplicateEntry,
                "توجد دورة فوترة مفتوحة حالياً. يرجى إغلاقها قبل فتح دورة جديدة.");
        }

        try
        {
            var cycle = BillingCycle.Open(
                _tenantProvider.StationId,
                command.CycleName,
                command.LockedKwhPrice,
                _dateTimeProvider.UtcNow);

            await _billingCycleRepository.AddAsync(cycle, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<long>.Success(cycle.Id);
        }
        catch (DomainException ex)
        {
            return Result<long>.Failure(ex.ErrorCode, ex.Message);
        }
    }

    public async Task<Result> CloseAsync(CloseBillingCycleCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "إغلاق دورة الفوترة متاح للمدير فقط.");
        }

        var cycle = await _billingCycleRepository.GetByIdAsync(command.BillingCycleId, ct);
        if (cycle is null || cycle.StationId != _tenantProvider.StationId)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "دورة الفوترة غير موجودة.");
        }

        try
        {
            cycle.Close(_dateTimeProvider.UtcNow);
            await _unitOfWork.SaveChangesAsync(ct);
            return Result.Success();
        }
        catch (DomainException ex)
        {
            return Result.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
