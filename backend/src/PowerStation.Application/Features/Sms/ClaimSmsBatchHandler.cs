using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Sms;

public sealed class ClaimSmsBatchHandler
{
    private static readonly TimeSpan StaleClaimWindow = TimeSpan.FromMinutes(5);

    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IStationRepository _stationRepository;
    private readonly ISmsOutboxRepository _smsOutboxRepository;
    private readonly IUnitOfWork _unitOfWork;

    public ClaimSmsBatchHandler(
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

    public async Task<Result<ClaimSmsBatchResultDto>> HandleAsync(
        ClaimSmsBatchCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        DateTime now = _dateTimeProvider.UtcNow;
        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result<ClaimSmsBatchResultDto>.Failure(
                ApplicationErrorCodes.StationInactive,
                "المحطة غير نشطة.");
        }

        if (!station.IsLicenseUsable(now))
        {
            return Result<ClaimSmsBatchResultDto>.Failure(
                ApplicationErrorCodes.StationLicenseExpired,
                "انتهت صلاحية ترخيص المحطة وفترة السماح.");
        }

        station.RecordGatewayHeartbeat(now);

        if (station.IsSmsGatewayPaused || !station.IsSmsEnabled)
        {
            await _unitOfWork.SaveChangesAsync(ct);
            return Result<ClaimSmsBatchResultDto>.Success(
                new ClaimSmsBatchResultDto(station.IsSmsGatewayPaused, []));
        }

        int batchSize = Math.Clamp(command.MaxBatchSize, 1, 10);
        var claimable = await _smsOutboxRepository.GetClaimableBatchAsync(
            station.Id,
            batchSize,
            now.Subtract(StaleClaimWindow),
            ct);

        try
        {
            var claimedDtos = new List<ClaimedSmsDto>(claimable.Count);
            foreach (var msg in claimable)
            {
                msg.Claim(now);
                claimedDtos.Add(new ClaimedSmsDto(
                    msg.Id,
                    msg.RecipientPhone,
                    msg.MessageBody,
                    msg.MessageType,
                    msg.Priority,
                    msg.AttemptCount,
                    msg.CreatedAtUtc));
            }

            await _unitOfWork.SaveChangesAsync(ct);

            return Result<ClaimSmsBatchResultDto>.Success(
                new ClaimSmsBatchResultDto(false, claimedDtos));
        }
        catch (DomainException ex)
        {
            return Result<ClaimSmsBatchResultDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }

    public async Task<Result<GatewayPingResultDto>> PingAsync(CancellationToken ct = default)
    {
        DateTime now = _dateTimeProvider.UtcNow;
        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result<GatewayPingResultDto>.Failure(
                ApplicationErrorCodes.StationInactive,
                "المحطة غير نشطة.");
        }

        station.RecordGatewayHeartbeat(now);
        await _unitOfWork.SaveChangesAsync(ct);

        return Result<GatewayPingResultDto>.Success(new GatewayPingResultDto(
            station.Id,
            station.Name,
            station.IsSmsEnabled,
            station.IsSmsGatewayPaused));
    }
}
