using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Sms;

public sealed class AcknowledgeSmsResultHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IStationRepository _stationRepository;
    private readonly ISmsOutboxRepository _smsOutboxRepository;
    private readonly IUnitOfWork _unitOfWork;

    public AcknowledgeSmsResultHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IStationRepository stationRepository,
        ISmsOutboxRepository smsOutboxRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _stationRepository = stationRepository;
        _smsOutboxRepository = smsOutboxRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result> HandleAsync(
        AcknowledgeSmsCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        DateTime now = _dateTimeProvider.UtcNow;
        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result.Failure(ApplicationErrorCodes.StationInactive, "المحطة غير نشطة.");
        }

        var message = await _smsOutboxRepository.GetByIdAsync(command.MessageId, ct);
        if (message is null || message.StationId != station.Id)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "الرسالة النصية غير موجودة.");
        }

        try
        {
            if (command.Sent)
            {
                message.MarkSent(now);
                station.RecordSmsSuccess(now);
            }
            else
            {
                message.MarkFailed(
                    command.ErrorMessage ?? "فشل إرسال الرسالة من تطبيق البوابة.",
                    now);
                station.RecordSmsFailure(now);
            }

            await _unitOfWork.SaveChangesAsync(ct);
            return Result.Success();
        }
        catch (DomainException ex)
        {
            return Result.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
