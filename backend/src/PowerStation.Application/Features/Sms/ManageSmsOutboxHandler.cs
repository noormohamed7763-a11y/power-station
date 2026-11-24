using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Sms;

public sealed class ManageSmsOutboxHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IStationRepository _stationRepository;
    private readonly ISmsOutboxRepository _smsOutboxRepository;
    private readonly IUnitOfWork _unitOfWork;

    public ManageSmsOutboxHandler(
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

    public async Task<Result<SmsOutboxOverviewDto>> GetOverviewAsync(
        SmsStatus? statusFilter = null,
        int take = 50,
        CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<SmsOutboxOverviewDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "عرض صندوق الرسائل النصية متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<SmsOutboxOverviewDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المحطة غير موجودة.");
        }

        DateTime now = _dateTimeProvider.UtcNow;
        var stats = await _smsOutboxRepository.GetStatsByStationAsync(station.Id, now.Date, ct);
        var recent = await _smsOutboxRepository.GetRecentByStationAsync(
            station.Id,
            statusFilter,
            Math.Clamp(take, 1, 200),
            ct);

        var items = new List<SmsOutboxItemDto>(recent.Count);
        foreach (var m in recent)
        {
            items.Add(new SmsOutboxItemDto(
                m.Id,
                m.SubscriberId,
                m.RecipientPhone,
                m.MessageBody,
                m.MessageType,
                m.Priority,
                m.Status,
                m.AttemptCount,
                m.LastError,
                m.CreatedAtUtc,
                m.SentAtUtc));
        }

        return Result<SmsOutboxOverviewDto>.Success(
            new SmsOutboxOverviewDto(BuildSummary(station, stats), items));
    }

    public async Task<Result<SmsStatusSummaryDto>> UpdateSettingsAsync(
        UpdateSmsSettingsCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<SmsStatusSummaryDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "تعديل إعدادات الرسائل النصية متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<SmsStatusSummaryDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المحطة غير موجودة.");
        }

        station.ConfigureSmsSettings(command.IsSmsEnabled, command.SendPhoneChangeAlertToOldNumber);
        await _unitOfWork.SaveChangesAsync(ct);

        var stats = await _smsOutboxRepository.GetStatsByStationAsync(
            station.Id,
            _dateTimeProvider.UtcNow.Date,
            ct);

        return Result<SmsStatusSummaryDto>.Success(BuildSummary(station, stats));
    }

    public async Task<Result> ResumeGatewayAsync(CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "استئناف بوابة الرسائل متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "المحطة غير موجودة.");
        }

        station.ResumeSmsGateway();
        await _unitOfWork.SaveChangesAsync(ct);
        return Result.Success();
    }

    public async Task<Result<int>> RetryFailedAsync(CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<int>.Failure(
                ApplicationErrorCodes.Forbidden,
                "إعادة محاولة الرسائل الفاشلة متاحة للمدير فقط.");
        }

        int resetCount = await _smsOutboxRepository.ResetFailedToPendingAsync(
            _tenantProvider.StationId,
            ct);

        if (resetCount > 0)
        {
            await _unitOfWork.SaveChangesAsync(ct);
        }

        return Result<int>.Success(resetCount);
    }

    public static SmsStatusSummaryDto BuildSummary(Station station, SmsOutboxStats stats)
    {
        string? alert = station.IsSmsGatewayPaused
            ? $"تنبيه هام: تم إيقاف بوابة الرسائل تلقائياً بعد {station.ConsecutiveSmsFailures} إخفاقات متتالية (يرجى التحقق من رصيد الشريحة أو تغطية الشبكة ثم استئناف البوابة)."
            : null;

        return new SmsStatusSummaryDto(
            station.IsSmsEnabled,
            station.SendPhoneChangeAlertToOldNumber,
            !string.IsNullOrWhiteSpace(station.SmsGatewayApiKeyHash),
            station.IsSmsGatewayPaused,
            station.ConsecutiveSmsFailures,
            stats.PendingCount,
            stats.ClaimedCount,
            stats.FailedCount,
            stats.SentTodayCount,
            station.LastSmsGatewayHeartbeatUtc,
            alert);
    }
}
