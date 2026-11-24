using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Features.Auth;

public sealed class RefreshTokenHandler
{
    private readonly ITokenService _tokenService;
    private readonly IUserRepository _userRepository;
    private readonly IStationRepository _stationRepository;
    private readonly IDateTimeProvider _dateTimeProvider;

    public RefreshTokenHandler(
        ITokenService tokenService,
        IUserRepository userRepository,
        IStationRepository stationRepository,
        IDateTimeProvider dateTimeProvider)
    {
        _tokenService = tokenService;
        _userRepository = userRepository;
        _stationRepository = stationRepository;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task<Result<AuthResponse>> HandleAsync(RefreshTokenCommand command, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(command.RefreshToken))
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.InvalidRefreshToken,
                "رمز التحديث غير صالح.");
        }

        var validation = await _tokenService.ValidateAndConsumeRefreshTokenAsync(command.RefreshToken, ct);
        if (!validation.IsValid)
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.InvalidRefreshToken,
                "رمز التحديث منتهي أو غير صالح.");
        }

        var user = await _userRepository.GetByIdAsync(validation.UserId, ct);
        if (user is null || !user.IsActive)
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.UserInactive,
                "تم إيقاف هذا الحساب من قبل إدارة المحطة.");
        }

        var station = await _stationRepository.GetByIdAsync(user.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.StationInactive,
                "حساب المحطة غير نشط حالياً.");
        }

        if (!station.IsLicenseUsable(_dateTimeProvider.UtcNow))
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.StationLicenseExpired,
                "انتهت صلاحية ترخيص المحطة وفترة السماح.");
        }

        var tokens = await _tokenService.IssueTokensAsync(user, ct);
        var response = new AuthResponse(
            tokens.AccessToken,
            tokens.RefreshToken,
            tokens.AccessTokenExpiresAtUtc,
            new AuthenticatedUserDto(user.Id, user.StationId, user.FullName, user.Phone, user.Role));

        return Result<AuthResponse>.Success(response);
    }
}
