using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Subscribers;

public sealed class AddExtraFeeHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly IUnitOfWork _unitOfWork;

    public AddExtraFeeHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        ISubscriberRepository subscriberRepository,
        ILedgerRepository ledgerRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _subscriberRepository = subscriberRepository;
        _ledgerRepository = ledgerRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<LedgerEntryDto>> HandleAsync(AddExtraFeeCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<LedgerEntryDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "إضافة الرسوم الإضافية متاحة للمدير فقط.");
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(command.SubscriberId, ct);
        if (subscriber is null || subscriber.StationId != _tenantProvider.StationId)
        {
            return Result<LedgerEntryDto>.Failure(ApplicationErrorCodes.NotFound, "المشترك غير موجود.");
        }

        try
        {
            DateTime now = _dateTimeProvider.UtcNow;
            var entry = subscriber.ApplyLedgerMovement(
                LedgerEntryType.ExtraFeeDebit,
                command.Amount,
                null,
                _tenantProvider.UserId,
                command.Description,
                now);

            await _ledgerRepository.AddAsync(entry, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<LedgerEntryDto>.Success(new LedgerEntryDto(
                entry.Id,
                entry.EntryType,
                entry.ReferenceId,
                entry.Amount,
                entry.BalanceAfter,
                entry.CreatedByUserId,
                entry.Description,
                entry.CreatedAtUtc));
        }
        catch (DomainException ex)
        {
            return Result<LedgerEntryDto>.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
