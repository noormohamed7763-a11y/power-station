using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Application.Features.Sms;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Subscribers;

public sealed class UpdateSubscriberPhoneHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ISubscriberPhoneHistoryRepository _phoneHistoryRepository;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IStationRepository? _stationRepository;
    private readonly ISmsOutboxRepository? _smsOutboxRepository;
    private readonly SmsTemplateBuilder _smsTemplateBuilder;

    public UpdateSubscriberPhoneHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        ISubscriberRepository subscriberRepository,
        ISubscriberPhoneHistoryRepository phoneHistoryRepository,
        IUnitOfWork unitOfWork,
        IStationRepository? stationRepository = null,
        ISmsOutboxRepository? smsOutboxRepository = null,
        SmsTemplateBuilder? smsTemplateBuilder = null)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _subscriberRepository = subscriberRepository;
        _phoneHistoryRepository = phoneHistoryRepository;
        _unitOfWork = unitOfWork;
        _stationRepository = stationRepository;
        _smsOutboxRepository = smsOutboxRepository;
        _smsTemplateBuilder = smsTemplateBuilder ?? new SmsTemplateBuilder();
    }

    public async Task<Result<UpdateSubscriberPhoneResultDto>> HandleAsync(
        UpdateSubscriberPhoneCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        var subscriber = await _subscriberRepository.GetByIdAsync(command.SubscriberId, ct);
        if (subscriber is null)
        {
            return Result<UpdateSubscriberPhoneResultDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المشترك غير موجود.");
        }

        if (!YemeniDataNormalizer.IsValidYemeniPhone(command.NewPhone))
        {
            return Result<UpdateSubscriberPhoneResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "رقم الهاتف الجديد غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).");
        }

        if (string.IsNullOrWhiteSpace(command.Reason))
        {
            return Result<UpdateSubscriberPhoneResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "يجب إدخال سبب واضح لتغيير رقم هاتف المشترك.");
        }

        string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.NewPhone);
        var sharedSubscribers = await FindSharedOtherMetersAsync(subscriber.Id, normalizedPhone, ct);

        Guid resolvedUuid = command.ClientUuid is { } uid && uid != Guid.Empty
            ? uid
            : Guid.NewGuid();

        if (command.ClientUuid is { } providedUuid && providedUuid != Guid.Empty)
        {
            var existingHistory = await _phoneHistoryRepository.GetByClientUuidAsync(providedUuid, ct);
            if (existingHistory is not null)
            {
                return Result<UpdateSubscriberPhoneResultDto>.Success(new UpdateSubscriberPhoneResultDto(
                    subscriber.Id,
                    true,
                    subscriber.Phone,
                    subscriber.PreviousPhone,
                    subscriber.PhoneUpdatedAtUtc,
                    sharedSubscribers));
            }
        }

        DateTime now = _dateTimeProvider.UtcNow;
        DateTime effectiveChangedAt = command.ChangedAtUtc ?? now;
        string oldPhone = subscriber.Phone;
        string deviceId = string.IsNullOrWhiteSpace(command.DeviceId) ? "API" : command.DeviceId.Trim();

        try
        {
            bool updated = subscriber.UpdatePhone(normalizedPhone, effectiveChangedAt, now);
            if (updated)
            {
                var historyEntry = SubscriberPhoneHistory.Create(
                    resolvedUuid,
                    subscriber.StationId,
                    subscriber.Id,
                    oldPhone,
                    normalizedPhone,
                    _tenantProvider.UserId,
                    deviceId,
                    command.Reason,
                    effectiveChangedAt,
                    now);

                await _phoneHistoryRepository.AddAsync(historyEntry, ct);

                if (_smsOutboxRepository is not null)
                {
                    await _smsOutboxRepository.ReroutePendingRecipientPhoneAsync(
                        subscriber.StationId,
                        subscriber.Id,
                        normalizedPhone,
                        ct);

                    if (_stationRepository is not null)
                    {
                        var station = await _stationRepository.GetByIdAsync(subscriber.StationId, ct);
                        if (station is { IsSmsEnabled: true })
                        {
                            await EnqueuePhoneChangeSmsAlertsAsync(
                                station,
                                subscriber,
                                oldPhone,
                                normalizedPhone,
                                resolvedUuid,
                                now,
                                ct);
                        }
                    }
                }

                await _unitOfWork.SaveChangesAsync(ct);
            }

            return Result<UpdateSubscriberPhoneResultDto>.Success(new UpdateSubscriberPhoneResultDto(
                subscriber.Id,
                updated,
                subscriber.Phone,
                subscriber.PreviousPhone,
                subscriber.PhoneUpdatedAtUtc,
                sharedSubscribers));
        }
        catch (DomainException ex)
        {
            return Result<UpdateSubscriberPhoneResultDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }

    public async Task<Result<IReadOnlyList<SubscriberPhoneHistoryDto>>> GetHistoryAsync(
        long subscriberId,
        CancellationToken ct = default)
    {
        var subscriber = await _subscriberRepository.GetByIdAsync(subscriberId, ct);
        if (subscriber is null)
        {
            return Result<IReadOnlyList<SubscriberPhoneHistoryDto>>.Failure(
                ApplicationErrorCodes.NotFound,
                "المشترك غير موجود.");
        }

        var entries = await _phoneHistoryRepository.GetBySubscriberAsync(subscriberId, ct);
        var dtos = new List<SubscriberPhoneHistoryDto>(entries.Count);
        foreach (var e in entries)
        {
            dtos.Add(new SubscriberPhoneHistoryDto(
                e.Id,
                e.ClientUuid,
                e.OldPhone,
                e.NewPhone,
                e.ChangedByUserId,
                e.DeviceId,
                e.Reason,
                e.ChangedAtUtc,
                e.SyncedAtUtc));
        }

        return Result<IReadOnlyList<SubscriberPhoneHistoryDto>>.Success(dtos);
    }

    private async Task<IReadOnlyList<SharedPhoneSubscriberDto>> FindSharedOtherMetersAsync(
        long currentSubscriberId,
        string normalizedPhone,
        CancellationToken ct)
    {
        var matches = await _subscriberRepository.FindByPhoneAsync(
            _tenantProvider.StationId,
            normalizedPhone,
            ct);

        if (matches.Count == 0)
        {
            return [];
        }

        var shared = new List<SharedPhoneSubscriberDto>();
        foreach (var match in matches)
        {
            if (match.Id != currentSubscriberId)
            {
                shared.Add(new SharedPhoneSubscriberDto(match.Id, match.FullName, match.MeterNumber));
            }
        }

        return shared;
    }

    private async Task EnqueuePhoneChangeSmsAlertsAsync(
        Station station,
        Subscriber subscriber,
        string oldPhone,
        string normalizedNewPhone,
        Guid changeUuid,
        DateTime now,
        CancellationToken ct)
    {
        string newRefKey = $"phone-new:{changeUuid}";
        if (!await _smsOutboxRepository!.ExistsByReferenceKeyAsync(station.Id, newRefKey, ct))
        {
            var confirmMsg = SmsOutboxMessage.Create(
                station.Id,
                subscriber.Id,
                normalizedNewPhone,
                _smsTemplateBuilder.BuildNewPhoneConfirmation(station.Name, subscriber.MeterNumber, normalizedNewPhone),
                SmsMessageType.PhoneChangeAlert,
                SmsPriority.Critical,
                newRefKey,
                now);
            await _smsOutboxRepository.AddAsync(confirmMsg, ct);
        }

        if (station.SendPhoneChangeAlertToOldNumber &&
            YemeniDataNormalizer.IsValidYemeniPhone(oldPhone))
        {
            string normalizedOld = YemeniDataNormalizer.NormalizeYemeniPhone(oldPhone);
            if (!string.Equals(normalizedOld, normalizedNewPhone, StringComparison.Ordinal))
            {
                string oldRefKey = $"phone-old:{changeUuid}";
                if (!await _smsOutboxRepository.ExistsByReferenceKeyAsync(station.Id, oldRefKey, ct))
                {
                    var alertMsg = SmsOutboxMessage.Create(
                        station.Id,
                        subscriber.Id,
                        normalizedOld,
                        _smsTemplateBuilder.BuildOldPhoneSecurityAlert(station.Name, subscriber.MeterNumber, normalizedNewPhone),
                        SmsMessageType.PhoneChangeAlert,
                        SmsPriority.Critical,
                        oldRefKey,
                        now);
                    await _smsOutboxRepository.AddAsync(alertMsg, ct);
                }
            }
        }
    }
}
