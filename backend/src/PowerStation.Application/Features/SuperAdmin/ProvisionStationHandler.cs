using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.SuperAdmin;

public sealed class ProvisionStationHandler
{
    private const string DefaultInitialZoneName = "المنطقة الرئيسية";
    private const string DefaultInitialCycleName = "الدورة الافتتاحية";
    private const string DefaultStandardPlanName = "التعرفة الموحدة";

    private readonly IPlatformRepository _platformRepository;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUnitOfWork _unitOfWork;

    public ProvisionStationHandler(
        IPlatformRepository platformRepository,
        IPasswordHasher passwordHasher,
        IDateTimeProvider dateTimeProvider,
        IUnitOfWork unitOfWork)
    {
        _platformRepository = platformRepository;
        _passwordHasher = passwordHasher;
        _dateTimeProvider = dateTimeProvider;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<ProvisionStationResultDto>> HandleAsync(
        ProvisionStationCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        if (!YemeniDataNormalizer.IsValidYemeniPhone(command.StationPhone))
        {
            return Result<ProvisionStationResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "رقم هاتف المحطة غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).");
        }

        if (!YemeniDataNormalizer.IsValidYemeniPhone(command.AdminPhone))
        {
            return Result<ProvisionStationResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "رقم هاتف مدير المحطة غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).");
        }

        if (string.IsNullOrWhiteSpace(command.AdminPassword) || command.AdminPassword.Length < 6)
        {
            return Result<ProvisionStationResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "كلمة مرور مدير المحطة يجب أن تكون 6 أحرف على الأقل.");
        }

        if (command.LicenseExpiresAtUtc == default)
        {
            return Result<ProvisionStationResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "تاريخ انتهاء الترخيص مطلوب.");
        }

        string normalizedStationPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.StationPhone);
        string normalizedAdminPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.AdminPhone);

        if (await _platformRepository.ExistsUserPhoneInAnyStationAsync(normalizedAdminPhone, ct))
        {
            return Result<ProvisionStationResultDto>.Failure(
                ApplicationErrorCodes.DuplicateEntry,
                "رقم هاتف مدير المحطة مستخدم بالفعل في محطة أخرى.");
        }

        DateTime now = _dateTimeProvider.UtcNow;
        DateTime licenseUtc = DateTime.SpecifyKind(command.LicenseExpiresAtUtc, DateTimeKind.Utc);
        string zoneName = string.IsNullOrWhiteSpace(command.InitialZoneName)
            ? DefaultInitialZoneName
            : command.InitialZoneName.Trim();
        string cycleName = string.IsNullOrWhiteSpace(command.InitialCycleName)
            ? DefaultInitialCycleName
            : command.InitialCycleName.Trim();

        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            // 1. Station
            var station = Station.Create(
                command.StationName,
                normalizedStationPhone,
                command.Address,
                command.DefaultKwhPrice,
                command.WeeklyFixedFee,
                command.MinimumCharge,
                command.DisconnectionThreshold,
                command.MaxOverdueWeeks,
                maxOfflineCashLimit: null,
                maxOfflineHoursLimit: null,
                licenseUtc,
                now);

            await _platformRepository.AddStationAsync(station, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            // 2. Default StandardUnifiedKwh SubscriptionPlan
            var defaultPlan = SubscriptionPlan.CreateStandardUnified(
                station.Id,
                DefaultStandardPlanName,
                command.WeeklyFixedFee,
                command.MinimumCharge,
                isDefault: true);
            await _platformRepository.AddSubscriptionPlanAsync(defaultPlan, ct);

            // 3. Default initial Zone
            var initialZone = Zone.Create(station.Id, zoneName, sortOrder: 1);
            await _platformRepository.AddZoneAsync(initialZone, ct);

            // 4. Initial open BillingCycle
            var initialCycle = BillingCycle.Open(station.Id, cycleName, command.DefaultKwhPrice, now);
            await _platformRepository.AddBillingCycleAsync(initialCycle, ct);

            // 5. Initial Station Admin user
            var adminUser = User.Create(
                station.Id,
                command.AdminFullName,
                normalizedAdminPhone,
                _passwordHasher.Hash(command.AdminPassword),
                UserRole.Admin,
                now);
            await _platformRepository.AddUserAsync(adminUser, ct);

            await _unitOfWork.SaveChangesAsync(ct);
            await _unitOfWork.CommitTransactionAsync(ct);

            return Result<ProvisionStationResultDto>.Success(new ProvisionStationResultDto(
                station.Id,
                station.Name,
                adminUser.Id,
                adminUser.Phone,
                defaultPlan.Id,
                initialZone.Id,
                initialCycle.Id,
                station.EvaluateLicenseStatus(now),
                station.LicenseExpiresAt,
                station.IsPerpetualLicense));
        }
        catch (DomainException ex)
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            return Result<ProvisionStationResultDto>.Failure(ex.ErrorCode, ex.Message);
        }
        catch
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            throw;
        }
    }
}
