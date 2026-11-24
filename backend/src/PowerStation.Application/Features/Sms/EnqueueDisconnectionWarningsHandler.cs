using System.Globalization;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Sms;

public sealed class EnqueueDisconnectionWarningsHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IStationRepository _stationRepository;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IInvoiceRepository _invoiceRepository;
    private readonly ISmsOutboxRepository _smsOutboxRepository;
    private readonly SmsTemplateBuilder _templateBuilder;
    private readonly IUnitOfWork _unitOfWork;

    public EnqueueDisconnectionWarningsHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IStationRepository stationRepository,
        ISubscriberRepository subscriberRepository,
        IInvoiceRepository invoiceRepository,
        ISmsOutboxRepository smsOutboxRepository,
        SmsTemplateBuilder templateBuilder,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _stationRepository = stationRepository;
        _subscriberRepository = subscriberRepository;
        _invoiceRepository = invoiceRepository;
        _smsOutboxRepository = smsOutboxRepository;
        _templateBuilder = templateBuilder;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<EnqueueDisconnectionWarningsResultDto>> HandleAsync(
        CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<EnqueueDisconnectionWarningsResultDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "إرسال إشعارات الفصل متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<EnqueueDisconnectionWarningsResultDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المحطة غير موجودة.");
        }

        if (!station.IsSmsEnabled)
        {
            return Result<EnqueueDisconnectionWarningsResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "خدمة الرسائل النصية غير مفعلة في إعدادات المحطة.");
        }

        DateTime now = _dateTimeProvider.UtcNow;
        string dayStamp = now.ToString("yyyyMMdd", CultureInfo.InvariantCulture);

        var subscribers = await _subscriberRepository.GetAllByStationAsync(station.Id, ct);
        var overdueWeeksMap = await _invoiceRepository.GetUnpaidOverdueWeeksByStationAsync(station.Id, ct);

        int enqueued = 0;
        int skipped = 0;

        foreach (var sub in subscribers)
        {
            int overdueWeeks = overdueWeeksMap.GetValueOrDefault(sub.Id, 0);
            if (!station.ShouldDisconnect(sub.CachedBalance, overdueWeeks, sub.ServiceStatus))
            {
                continue;
            }

            if (!YemeniDataNormalizer.IsValidYemeniPhone(sub.Phone))
            {
                continue;
            }

            string refKey = $"disc:{station.Id}:{sub.Id}:{dayStamp}";
            if (await _smsOutboxRepository.ExistsByReferenceKeyAsync(station.Id, refKey, ct))
            {
                skipped++;
                continue;
            }

            string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(sub.Phone);
            string body = _templateBuilder.BuildDisconnectionWarning(
                station.Name,
                sub.MeterNumber,
                sub.CachedBalance,
                overdueWeeks);

            var msg = SmsOutboxMessage.Create(
                station.Id,
                sub.Id,
                normalizedPhone,
                body,
                SmsMessageType.DisconnectionWarning,
                SmsPriority.High,
                refKey,
                now);

            await _smsOutboxRepository.AddAsync(msg, ct);
            enqueued++;
        }

        if (enqueued > 0)
        {
            await _unitOfWork.SaveChangesAsync(ct);
        }

        return Result<EnqueueDisconnectionWarningsResultDto>.Success(
            new EnqueueDisconnectionWarningsResultDto(enqueued, skipped));
    }
}
