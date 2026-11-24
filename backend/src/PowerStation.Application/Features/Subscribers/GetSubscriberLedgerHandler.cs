using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Features.Subscribers;

public sealed class GetSubscriberLedgerHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ILedgerRepository _ledgerRepository;

    public GetSubscriberLedgerHandler(
        ICurrentTenantProvider tenantProvider,
        ISubscriberRepository subscriberRepository,
        ILedgerRepository ledgerRepository)
    {
        _tenantProvider = tenantProvider;
        _subscriberRepository = subscriberRepository;
        _ledgerRepository = ledgerRepository;
    }

    public async Task<Result<PagedResult<LedgerEntryDto>>> HandleAsync(
        GetSubscriberLedgerQuery query,
        CancellationToken ct = default)
    {
        var subscriber = await _subscriberRepository.GetByIdAsync(query.SubscriberId, ct);
        if (subscriber is null || subscriber.StationId != _tenantProvider.StationId)
        {
            return Result<PagedResult<LedgerEntryDto>>.Failure(ApplicationErrorCodes.NotFound, "المشترك غير موجود.");
        }

        int page = Math.Max(1, query.Page);
        int pageSize = Math.Clamp(query.PageSize, 1, 200);

        var (items, totalCount) = await _ledgerRepository.GetBySubscriberAsync(subscriber.Id, page, pageSize, ct);
        var dtos = items.Select(e => new LedgerEntryDto(
            e.Id,
            e.EntryType,
            e.ReferenceId,
            e.Amount,
            e.BalanceAfter,
            e.CreatedByUserId,
            e.Description,
            e.CreatedAtUtc)).ToList();

        return Result<PagedResult<LedgerEntryDto>>.Success(new PagedResult<LedgerEntryDto>(
            dtos,
            totalCount,
            page,
            pageSize));
    }
}
