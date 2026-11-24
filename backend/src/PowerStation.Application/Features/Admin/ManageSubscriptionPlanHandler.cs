using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Admin;

public sealed class ManageSubscriptionPlanHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly ISubscriptionPlanRepository _planRepository;
    private readonly IUnitOfWork _unitOfWork;

    public ManageSubscriptionPlanHandler(
        ICurrentTenantProvider tenantProvider,
        ISubscriptionPlanRepository planRepository,
        IUnitOfWork unitOfWork)
    {
        _tenantProvider = tenantProvider;
        _planRepository = planRepository;
        _unitOfWork = unitOfWork;
    }

    public async Task<Result<long>> CreateAsync(CreateSubscriptionPlanCommand command, CancellationToken ct = default)
    {
        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<long>.Failure(
                ApplicationErrorCodes.Forbidden,
                "إدارة خطط الاشتراك متاحة للمدير فقط.");
        }

        try
        {
            SubscriptionPlan plan = command.PlanType switch
            {
                SubscriptionPlanType.StandardUnifiedKwh => SubscriptionPlan.CreateStandardUnified(
                    _tenantProvider.StationId,
                    command.Name,
                    command.WeeklyFixedFee,
                    command.MinimumCharge,
                    command.IsDefault),

                SubscriptionPlanType.FixedFlatRate => SubscriptionPlan.CreateFixedFlatRate(
                    _tenantProvider.StationId,
                    command.Name,
                    command.FixedWeeklyAmount ?? -1L,
                    command.IsDefault),

                SubscriptionPlanType.CustomKwhRate => SubscriptionPlan.CreateCustomKwhRate(
                    _tenantProvider.StationId,
                    command.Name,
                    command.CustomKwhPrice ?? 0L,
                    command.WeeklyFixedFee,
                    command.MinimumCharge,
                    command.IsDefault),

                SubscriptionPlanType.ExemptOrSubsidized => SubscriptionPlan.CreateExemptOrSubsidized(
                    _tenantProvider.StationId,
                    command.Name,
                    command.DiscountAmount,
                    command.WeeklyFixedFee,
                    command.IsDefault),

                _ => throw new DomainException(
                    DomainErrorCodes.InvalidPlanConfiguration,
                    "نوع خطة الاشتراك غير صالح.")
            };

            await _planRepository.AddAsync(plan, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return Result<long>.Success(plan.Id);
        }
        catch (DomainException ex)
        {
            return Result<long>.Failure(ex.ErrorCode, ex.Message);
        }
    }
}
