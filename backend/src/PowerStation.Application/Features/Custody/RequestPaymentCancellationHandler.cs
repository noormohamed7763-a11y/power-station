using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Custody;

public sealed class RequestPaymentCancellationHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IPaymentRepository _paymentRepository;
    private readonly IUnitOfWork _unitOfWork;

    public RequestPaymentCancellationHandler(
        ICurrentTenantProvider tenantProvider,
        IPaymentRepository paymentRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _paymentRepository = paymentRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result> HandleAsync(RequestPaymentCancellationCommand command, CancellationToken ct = default)
    {
        var payment = await _paymentRepository.GetByIdAsync(command.PaymentId, ct);
        return await RequestInternalAsync(payment, command.Reason, ct);
    }

    public async Task<Result> HandleByUuidAsync(Guid clientReceiptUuid, string reason, CancellationToken ct = default)
    {
        var payment = await _paymentRepository.GetByClientReceiptUuidAsync(clientReceiptUuid, ct);
        return await RequestInternalAsync(payment, reason, ct);
    }

    private async Task<Result> RequestInternalAsync(
        Domain.Entities.Payment? payment,
        string reason,
        CancellationToken ct)
    {
        if (payment is null || payment.StationId != _tenantProvider.StationId)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "السند غير موجود.");
        }

        if (_tenantProvider.Role != UserRole.Admin && payment.CollectedByUserId != _tenantProvider.UserId)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "لا يمكنك طلب إلغاء سند قام بتحصيله موظف آخر.");
        }

        try
        {
            payment.RequestCancellation(_tenantProvider.UserId, reason);
            await _unitOfWork.SaveChangesAsync(ct);
            return Result.Success();
        }
        catch (DomainException ex)
        {
            return Result.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
