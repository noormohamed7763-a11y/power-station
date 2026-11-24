using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Admin;

public sealed class ToggleEmployeeStatusHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IUserRepository _userRepository;
    private readonly ITokenService _tokenService;
    private readonly IUnitOfWork _unitOfWork;

    public ToggleEmployeeStatusHandler(
        ICurrentTenantProvider tenantProvider,
        IUserRepository userRepository,
        ITokenService tokenService,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _userRepository = userRepository;
        _tokenService = tokenService;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result> HandleAsync(ToggleEmployeeStatusCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "تعديل حالة الموظف متاح للمدير فقط.");
        }

        var employee = await _userRepository.GetByIdAsync(command.EmployeeUserId, ct);
        if (employee is null || employee.StationId != _tenantProvider.StationId)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "الموظف غير موجود.");
        }

        if (command.IsActive)
        {
            employee.Activate();
        }
        else
        {
            employee.Deactivate();
            await _tokenService.RevokeAllForUserAsync(employee.Id, ct);
        }

        await _unitOfWork.SaveChangesAsync(ct);
        return Result.Success();
    }
}
