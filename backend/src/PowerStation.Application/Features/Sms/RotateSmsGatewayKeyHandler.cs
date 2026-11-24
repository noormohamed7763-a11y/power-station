using System.Security.Cryptography;
using System.Text;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Sms;

public sealed class RotateSmsGatewayKeyHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IStationRepository _stationRepository;
    private readonly IUnitOfWork _unitOfWork;

    public RotateSmsGatewayKeyHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IStationRepository stationRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _stationRepository = stationRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<RotateSmsGatewayKeyResultDto>> HandleAsync(CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<RotateSmsGatewayKeyResultDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "توليد مفتاح بوابة الرسائل متاح للمدير فقط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<RotateSmsGatewayKeyResultDto>.Failure(
                ApplicationErrorCodes.NotFound,
                "المحطة غير موجودة.");
        }

        Span<byte> randomBytes = stackalloc byte[32];
        RandomNumberGenerator.Fill(randomBytes);

        string plaintextKey = $"psgw_{Convert.ToHexStringLower(randomBytes)}";
        string keyHash = ComputeSha256Hex(plaintextKey);

        DateTime now = _dateTimeProvider.UtcNow;
        station.SetSmsGatewayApiKeyHash(keyHash);
        await _unitOfWork.SaveChangesAsync(ct);

        return Result<RotateSmsGatewayKeyResultDto>.Success(
            new RotateSmsGatewayKeyResultDto(plaintextKey, now));
    }

    public static string ComputeSha256Hex(string rawKey)
    {
        byte[] utf8 = Encoding.UTF8.GetBytes(rawKey.Trim());
        Span<byte> hash = stackalloc byte[32];
        SHA256.HashData(utf8, hash);
        return Convert.ToHexStringLower(hash);
    }
}
