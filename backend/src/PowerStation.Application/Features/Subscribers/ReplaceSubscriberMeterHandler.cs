using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Subscribers;

public sealed class ReplaceSubscriberMeterHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IMeterReplacementRepository _meterReplacementRepository;
    private readonly IUnitOfWork _unitOfWork;

    public ReplaceSubscriberMeterHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        ISubscriberRepository subscriberRepository,
        IMeterReplacementRepository meterReplacementRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _subscriberRepository = subscriberRepository;
        _meterReplacementRepository = meterReplacementRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<MeterReplacementDto>> HandleAsync(
        ReplaceSubscriberMeterCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        if (!Enum.IsDefined(command.ReplacementType))
        {
            return Result<MeterReplacementDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "نوع عملية استبدال أو تصفير العداد غير صالح.");
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(command.SubscriberId, ct);
        if (subscriber is null)
        {
            return Result<MeterReplacementDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المشترك غير موجود.");
        }

        Guid resolvedUuid = command.ClientUuid is { } uid && uid != Guid.Empty
            ? uid
            : Guid.NewGuid();

        if (command.ClientUuid is { } providedUuid && providedUuid != Guid.Empty)
        {
            var existing = await _meterReplacementRepository.GetByClientUuidAsync(providedUuid, ct);
            if (existing is not null)
            {
                return Result<MeterReplacementDto>.Success(MapToDto(existing));
            }
        }

        string normalizedNewMeter;
        if (command.ReplacementType == MeterReplacementType.BurntOrFaulty)
        {
            normalizedNewMeter = YemeniDataNormalizer.NormalizeDigits(command.NewMeterNumber).Trim();
            if (string.IsNullOrWhiteSpace(normalizedNewMeter))
            {
                return Result<MeterReplacementDto>.Failure(
                    ApplicationErrorCodes.ValidationFailed,
                    "رقم العداد الجديد مطلوب عند استبدال عداد تالف أو محترق.");
            }
        }
        else
        {
            string candidate = YemeniDataNormalizer.NormalizeDigits(command.NewMeterNumber).Trim();
            normalizedNewMeter = string.IsNullOrWhiteSpace(candidate)
                ? subscriber.MeterNumber
                : candidate;
        }

        if (!string.Equals(normalizedNewMeter, subscriber.MeterNumber, StringComparison.Ordinal))
        {
            bool exists = await _subscriberRepository.ExistsByMeterNumberAsync(
                _tenantProvider.StationId,
                normalizedNewMeter,
                ct);

            if (exists)
            {
                return Result<MeterReplacementDto>.Failure(
                    ApplicationErrorCodes.DuplicateEntry,
                    "رقم العداد الجديد مسجل لمشترك آخر في هذه المحطة.");
            }
        }

        DateTime now = _dateTimeProvider.UtcNow;
        DateTime effectiveReplacedAt = command.ReplacedAtUtc ?? now;
        string deviceId = string.IsNullOrWhiteSpace(command.DeviceId) ? "API" : command.DeviceId.Trim();

        try
        {
            var replacement = MeterReplacement.Create(
                resolvedUuid,
                subscriber.StationId,
                subscriber.Id,
                subscriber.MeterNumber,
                normalizedNewMeter,
                command.ReplacementType,
                command.OldMeterFinalReading,
                command.NewMeterInitialReading,
                _tenantProvider.UserId,
                deviceId,
                command.Reason,
                effectiveReplacedAt,
                now);

            subscriber.ReplaceMeter(replacement.NewMeterNumber, command.NewMeterInitialReading, now);

            await _meterReplacementRepository.AddAsync(replacement, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<MeterReplacementDto>.Success(MapToDto(replacement));
        }
        catch (DomainException ex)
        {
            return Result<MeterReplacementDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }

    public async Task<Result<IReadOnlyList<MeterReplacementDto>>> GetReplacementsAsync(
        long subscriberId,
        CancellationToken ct = default)
    {
        var subscriber = await _subscriberRepository.GetByIdAsync(subscriberId, ct);
        if (subscriber is null)
        {
            return Result<IReadOnlyList<MeterReplacementDto>>.Failure(
                ApplicationErrorCodes.NotFound,
                "المشترك غير موجود.");
        }

        var replacements = await _meterReplacementRepository.GetBySubscriberAsync(subscriberId, ct);
        var dtos = new List<MeterReplacementDto>(replacements.Count);
        foreach (var r in replacements)
        {
            dtos.Add(MapToDto(r));
        }

        return Result<IReadOnlyList<MeterReplacementDto>>.Success(dtos);
    }

    private static MeterReplacementDto MapToDto(MeterReplacement r) => new(
        r.Id,
        r.ClientUuid,
        r.SubscriberId,
        r.OldMeterNumber,
        r.NewMeterNumber,
        r.ReplacementType,
        r.OldMeterFinalReading,
        r.NewMeterInitialReading,
        r.ReplacedByUserId,
        r.DeviceId,
        r.Reason,
        r.ReplacedAtUtc,
        r.SyncedAtUtc);
}
