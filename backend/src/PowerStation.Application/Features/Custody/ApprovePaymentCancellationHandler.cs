using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Custody;

public sealed class ApprovePaymentCancellationHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly IUnitOfWork _unitOfWork;

    public ApprovePaymentCancellationHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IPaymentRepository paymentRepository,
        ISubscriberRepository subscriberRepository,
        ILedgerRepository ledgerRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _paymentRepository = paymentRepository;
        _subscriberRepository = subscriberRepository;
        _ledgerRepository = ledgerRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result> HandleAsync(ApprovePaymentCancellationCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result.Failure(
                ApplicationErrorCodes.Forbidden,
                "اعتماد إلغاء السندات متاح للمدير فقط.");
        }

        var payment = await _paymentRepository.GetByIdAsync(command.PaymentId, ct);
        if (payment is null || payment.StationId != _tenantProvider.StationId)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "السند غير موجود.");
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(payment.SubscriberId, ct);
        if (subscriber is null)
        {
            return Result.Failure(ApplicationErrorCodes.NotFound, "المشترك المرتبط بالسند غير موجود.");
        }

        DateTime now = _dateTimeProvider.UtcNow;
        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            payment.ApproveCancellation(_tenantProvider.UserId, _tenantProvider.Role, now);

            var reversalEntry = subscriber.ApplyLedgerMovement(
                LedgerEntryType.PaymentReversalDebit,
                payment.AmountPaid,
                payment.Id,
                _tenantProvider.UserId,
                $"عكس سند قبض ملغى رقم {payment.LocalReceiptCode}",
                now);

            await _ledgerRepository.AddAsync(reversalEntry, ct);
            await _unitOfWork.SaveChangesAsync(ct);
            await _unitOfWork.CommitTransactionAsync(ct);

            return Result.Success();
        }
        catch (DomainException ex)
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            return Result.Failure(ex.ErrorCode, ex.Message);
        }
        catch
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            throw;
        }
    }
}
