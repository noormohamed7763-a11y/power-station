using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Custody;

public sealed class SettleEmployeeCustodyHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUserRepository _userRepository;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ICashSettlementRepository _settlementRepository;
    private readonly IUnitOfWork _unitOfWork;

    public SettleEmployeeCustodyHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IUserRepository userRepository,
        IPaymentRepository paymentRepository,
        ICashSettlementRepository settlementRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _userRepository = userRepository;
        _paymentRepository = paymentRepository;
        _settlementRepository = settlementRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<SettlementResultDto>> HandleAsync(
        SettleEmployeeCustodyCommand command,
        CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<SettlementResultDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "تصفية العهدة النقدية متاحة للمدير فقط.");
        }

        var employee = await _userRepository.GetByIdAsync(command.EmployeeUserId, ct);
        if (employee is null || employee.StationId != _tenantProvider.StationId)
        {
            return Result<SettlementResultDto>.Failure(ApplicationErrorCodes.NotFound, "الموظف غير موجود.");
        }

        var unsettledPayments = await _paymentRepository.GetUnsettledByEmployeeAsync(
            _tenantProvider.StationId,
            employee.Id,
            ct);

        var activePayments = unsettledPayments
            .Where(p => p.Status == PaymentStatus.Active && !p.IsSettled)
            .ToList();

        if (activePayments.Count == 0)
        {
            return Result<SettlementResultDto>.Failure(
                ApplicationErrorCodes.NoUnsettledPayments,
                "لا توجد سندات نشطة قابلة للتصفية في عهدة هذا الموظف.");
        }

        long totalCollected = activePayments.Sum(p => p.AmountPaid);
        DateTime now = _dateTimeProvider.UtcNow;

        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            var settlement = CashSettlement.Create(
                _tenantProvider.StationId,
                employee.Id,
                _tenantProvider.UserId,
                _tenantProvider.Role,
                totalCollected,
                activePayments.Count,
                command.Notes,
                now);

            await _settlementRepository.AddAsync(settlement, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            foreach (var payment in activePayments)
            {
                payment.AssignToSettlement(settlement.Id);
            }

            await _unitOfWork.SaveChangesAsync(ct);
            await _unitOfWork.CommitTransactionAsync(ct);

            return Result<SettlementResultDto>.Success(new SettlementResultDto(
                settlement.Id,
                settlement.EmployeeUserId,
                settlement.TotalCollectedAmount,
                settlement.ReceiptsCount,
                settlement.SettledAtUtc));
        }
        catch (DomainException ex)
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            return Result<SettlementResultDto>.Failure(ex.ErrorCode, ex.Message);
        }
        catch
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            throw;
        }
    }
}
