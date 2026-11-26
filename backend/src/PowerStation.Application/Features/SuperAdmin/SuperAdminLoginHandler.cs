using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed class SuperAdminLoginHandler
{
    private readonly IPlatformRepository _platformRepository;
    private readonly IPasswordHasher _passwordHasher;
    private readonly ITokenService _tokenService;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUnitOfWork _unitOfWork;

    public SuperAdminLoginHandler(
        IPlatformRepository platformRepository,
        IPasswordHasher passwordHasher,
        ITokenService tokenService,
        IDateTimeProvider dateTimeProvider,
        IUnitOfWork unitOfWork)
    {
        _platformRepository = platformRepository;
        _passwordHasher = passwordHasher;
        _tokenService = tokenService;
        _dateTimeProvider = dateTimeProvider;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<SuperAdminAuthResponse>> HandleAsync(
        SuperAdminLoginCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        string normalizedUsername = command.Username?.Trim().ToLowerInvariant() ?? string.Empty;
        if (string.IsNullOrEmpty(normalizedUsername) || string.IsNullOrEmpty(command.Password))
        {
            return Result<SuperAdminAuthResponse>.Failure(
                ApplicationErrorCodes.InvalidCredentials,
                "اسم المستخدم أو كلمة المرور غير صحيحة.");
        }

        var admin = await _platformRepository.GetAdministratorByUsernameAsync(normalizedUsername, ct);
        if (admin is null || !_passwordHasher.Verify(command.Password, admin.PasswordHash))
        {
            return Result<SuperAdminAuthResponse>.Failure(
                ApplicationErrorCodes.InvalidCredentials,
                "اسم المستخدم أو كلمة المرور غير صحيحة.");
        }

        if (!admin.IsActive)
        {
            return Result<SuperAdminAuthResponse>.Failure(
                ApplicationErrorCodes.PlatformAdminInactive,
                "حساب مدير المنصة غير نشط حالياً.");
        }

        admin.RecordLogin(_dateTimeProvider.UtcNow);
        await _unitOfWork.SaveChangesAsync(ct);

        var token = _tokenService.GenerateSuperAdminAccessToken(admin);

        return Result<SuperAdminAuthResponse>.Success(new SuperAdminAuthResponse(
            token.AccessToken,
            token.AccessTokenExpiresAtUtc,
            admin.Id,
            admin.FullName,
            admin.Username));
    }
}
