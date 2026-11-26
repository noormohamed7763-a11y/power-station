using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Subscribers;

public sealed class CreateSubscriberHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IStationRepository? _stationRepository;

    public CreateSubscriberHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        ISubscriberRepository subscriberRepository,
        ILedgerRepository ledgerRepository,
        IUnitOfWork unitOfWork,
        IStationRepository? stationRepository = null)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _subscriberRepository = subscriberRepository;
        _ledgerRepository = ledgerRepository;
        _unitOfWork = unitOfWork;
        _stationRepository = stationRepository;
    }

    public async Task<Result<SubscriberDto>> HandleAsync(CreateSubscriberCommand command, CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;

        if (_stationRepository is not null)
        {
            var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
            var licenseError = LicenseGuard.CheckNewOperations(station, now);
            if (licenseError is not null)
            {
                return Result<SubscriberDto>.Failure(licenseError);
            }
        }

        string normalizedMeter = YemeniDataNormalizer.NormalizeDigits(command.MeterNumber).Trim();
        if (string.IsNullOrWhiteSpace(normalizedMeter))
        {
            return Result<SubscriberDto>.Failure(ApplicationErrorCodes.ValidationFailed, "رقم العداد مطلوب.");
        }

        bool meterExists = await _subscriberRepository.ExistsByMeterNumberAsync(
            _tenantProvider.StationId,
            normalizedMeter,
            ct);

        if (meterExists)
        {
            return Result<SubscriberDto>.Failure(
                ApplicationErrorCodes.DuplicateEntry,
                "رقم العداد مسجل لمشترك آخر في هذه المحطة.");
        }

        string normalizedName = YemeniDataNormalizer.NormalizeArabicText(command.FullName);
        string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.Phone);

        try
        {
            var subscriber = Subscriber.Create(
                _tenantProvider.StationId,
                command.ZoneId,
                command.SubscriptionPlanId,
                command.RouteSequence,
                command.FullName,
                normalizedName,
                normalizedPhone,
                normalizedMeter,
                command.InitialMeterReading,
                now);

            await _subscriberRepository.AddAsync(subscriber, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            if (command.OpeningBalance != 0L)
            {
                var openingEntry = subscriber.ApplyLedgerMovement(
                    LedgerEntryType.OpeningBalance,
                    command.OpeningBalance,
                    null,
                    _tenantProvider.UserId,
                    "رصيد افتتاحي عند التسجيل",
                    now);

                await _ledgerRepository.AddAsync(openingEntry, ct);
                await _unitOfWork.SaveChangesAsync(ct);
            }

            return Result<SubscriberDto>.Success(new SubscriberDto(
                subscriber.Id,
                subscriber.ZoneId,
                subscriber.SubscriptionPlanId,
                subscriber.RouteSequence,
                subscriber.FullName,
                subscriber.NormalizedName,
                subscriber.Phone,
                subscriber.MeterNumber,
                subscriber.LastMeterReading,
                subscriber.CachedBalance,
                subscriber.ServiceStatus,
                subscriber.PreviousPhone,
                subscriber.PhoneUpdatedAtUtc));
        }
        catch (DomainException ex)
        {
            return Result<SubscriberDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
