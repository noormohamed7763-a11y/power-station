using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Admin;

public sealed class CreateEmployeeHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUserRepository _userRepository;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IUnitOfWork _unitOfWork;

    public CreateEmployeeHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IUserRepository userRepository,
        IPasswordHasher passwordHasher,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _userRepository = userRepository;
        _passwordHasher = passwordHasher;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<EmployeeDto>> HandleAsync(CreateEmployeeCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<EmployeeDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "إنشاء حسابات الموظفين متاح للمدير فقط.");
        }

        string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(command.Phone);
        if (!YemeniDataNormalizer.IsValidYemeniPhone(normalizedPhone))
        {
            return Result<EmployeeDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "رقم الهاتف اليمني غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(command.Password) || command.Password.Length < 6)
        {
            return Result<EmployeeDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "كلمة المرور يجب أن تتكون من 6 أحرف على الأقل.");
        }

        bool exists = await _userRepository.ExistsByPhoneAsync(_tenantProvider.StationId, normalizedPhone, ct);
        if (exists)
        {
            return Result<EmployeeDto>.Failure(
                ApplicationErrorCodes.DuplicateEntry,
                "رقم الهاتف مسجل لموظف آخر في المحطة.");
        }

        try
        {
            string passwordHash = _passwordHasher.Hash(command.Password);
            var employee = User.Create(
                _tenantProvider.StationId,
                command.FullName,
                normalizedPhone,
                passwordHash,
                UserRole.Employee,
                _dateTimeProvider.UtcNow);

            await _userRepository.AddAsync(employee, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<EmployeeDto>.Success(new EmployeeDto(
                employee.Id,
                employee.FullName,
                employee.Phone,
                employee.Role,
                employee.IsActive,
                employee.LastSyncAt));
        }
        catch (DomainException ex)
        {
            return Result<EmployeeDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
