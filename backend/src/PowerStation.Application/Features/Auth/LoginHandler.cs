using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;

namespace PowerStation.Application.Features.Auth;

public sealed class LoginHandler
{
    private readonly IUserRepository _userRepository;
    private readonly IStationRepository _stationRepository;
    private readonly IPasswordHasher _passwordHasher;
    private readonly ITokenService _tokenService;
    private readonly IDateTimeProvider _dateTimeProvider;

    public LoginHandler(
        IUserRepository userRepository,
        IStationRepository stationRepository,
        IPasswordHasher passwordHasher,
        ITokenService tokenService,
        IDateTimeProvider dateTimeProvider)
    {
        _userRepository = userRepository;
        _stationRepository = stationRepository;
        _passwordHasher = passwordHasher;
        _tokenService = tokenService;
        _dateTimeProvider = dateTimeProvider;
    }

    public async Task<Result<AuthResponse>> HandleAsync(LoginCommand command, CancellationToken ct = default)
    {
        string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.Phone);
        if (string.IsNullOrEmpty(normalizedPhone) || string.IsNullOrEmpty(command.Password))
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.InvalidCredentials,
                "رقم الهاتف أو كلمة المرور غير صحيحة.");
        }

        var user = await _userRepository.GetByPhoneAsync(normalizedPhone, ct);
        if (user is null || !_passwordHasher.Verify(command.Password, user.PasswordHash))
        {
            return Result<AuthResponse>.Failure(
                ApplicationErrorCodes.InvalidCredentials,
                "رقم الهاتف أو كلمة المرور غير صحيحة.");
        }

        if (!user.IsActive)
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
                "انتهت صلاحية ترخيص المحطة وفترة السماح. يرجى تجديد الترخيص.");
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
