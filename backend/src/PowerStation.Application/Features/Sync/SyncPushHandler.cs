using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Tariffs;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Sync;

public sealed class SyncPushHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IStationRepository _stationRepository;
    private readonly IUserRepository _userRepository;
    private readonly IBillingCycleRepository _billingCycleRepository;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly ISubscriptionPlanRepository _subscriptionPlanRepository;
    private readonly IMeterReadingRepository _meterReadingRepository;
    private readonly IInvoiceRepository _invoiceRepository;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly ITariffCalculatorResolver _tariffResolver;

    public SyncPushHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        IUnitOfWork unitOfWork,
        IStationRepository stationRepository,
        IUserRepository userRepository,
        IBillingCycleRepository billingCycleRepository,
        ISubscriberRepository subscriberRepository,
        ISubscriptionPlanRepository subscriptionPlanRepository,
        IMeterReadingRepository meterReadingRepository,
        IInvoiceRepository invoiceRepository,
        IPaymentRepository paymentRepository,
        ILedgerRepository ledgerRepository,
        ITariffCalculatorResolver tariffResolver)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _unitOfWork = unitOfWork;
        _stationRepository = stationRepository;
        _userRepository = userRepository;
        _billingCycleRepository = billingCycleRepository;
        _subscriberRepository = subscriberRepository;
        _subscriptionPlanRepository = subscriptionPlanRepository;
        _meterReadingRepository = meterReadingRepository;
        _invoiceRepository = invoiceRepository;
        _paymentRepository = paymentRepository;
        _ledgerRepository = ledgerRepository;
        _tariffResolver = tariffResolver;
    }

    public async Task<Result<SyncPushResult>> HandleAsync(SyncPushCommand command, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        DateTime now = _dateTimeProvider.UtcNow;
        var eligibility = await ValidateSyncEligibilityAsync(now, ct);
        if (eligibility.IsFailure)
        {
            return Result<SyncPushResult>.Failure(eligibility.Error!);
        }

        var (user, station) = eligibility.Value;
        var acknowledgedReadings = new List<Guid>(command.Readings.Count);
        var acknowledgedPayments = new List<Guid>(command.Payments.Count);
        var flaggedDuplicateReadings = new List<Guid>();
        var processedCycleReadingsInBatch = new HashSet<(long SubscriberId, long BillingCycleId)>();

        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            BillingCycle? openCycle = command.Readings.Count > 0
                ? await _billingCycleRepository.GetOpenCycleAsync(station.Id, ct)
                : null;

            foreach (var item in command.Readings.OrderBy(r => r.ReadAtUtc))
            {
                var readingError = await ProcessReadingAsync(
                    item,
                    user,
                    station,
                    openCycle,
                    now,
                    processedCycleReadingsInBatch,
                    acknowledgedReadings,
                    flaggedDuplicateReadings,
                    ct);

                if (readingError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(readingError);
                }
            }

            foreach (var item in command.Payments.OrderBy(p => p.CollectedAtUtc))
            {
                var paymentError = await ProcessPaymentAsync(item, user, station, now, acknowledgedPayments, ct);
                if (paymentError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(paymentError);
                }
            }

            user.RecordSync(now);
            await _unitOfWork.SaveChangesAsync(ct);
            await _unitOfWork.CommitTransactionAsync(ct);

            return Result<SyncPushResult>.Success(new SyncPushResult(
                acknowledgedReadings,
                acknowledgedPayments,
                flaggedDuplicateReadings,
                now));
        }
        catch (DomainException ex)
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            return Result<SyncPushResult>.Failure(ex.ErrorCode, ex.Message);
        }
        catch
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            throw;
        }
    }

    private async Task<Result<(User User, Station Station)>> ValidateSyncEligibilityAsync(
        DateTime now,
        CancellationToken ct)
    {
        var user = await _userRepository.GetByIdAsync(_tenantProvider.UserId, ct);
        if (user is null || !user.IsActive)
        {
            return Result<(User, Station)>.Failure(ApplicationErrorCodes.UserInactive, "حساب المستخدم غير نشط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null || !station.IsActive)
        {
            return Result<(User, Station)>.Failure(ApplicationErrorCodes.StationInactive, "المحطة غير نشطة.");
        }

        if (!station.IsLicenseUsable(now))
        {
            return Result<(User, Station)>.Failure(
                ApplicationErrorCodes.StationLicenseExpired,
                "انتهت صلاحية ترخيص المحطة وفترة السماح.");
        }

        return Result<(User, Station)>.Success((user, station));
    }

    private async Task<ApiError?> ProcessReadingAsync(
        SyncReadingItem item,
        User user,
        Station station,
        BillingCycle? openCycle,
        DateTime now,
        HashSet<(long SubscriberId, long BillingCycleId)> processedCycleReadingsInBatch,
        List<Guid> acknowledgedReadings,
        List<Guid> flaggedDuplicateReadings,
        CancellationToken ct)
    {
        if (await _meterReadingRepository.GetByClientUuidAsync(item.ClientUuid, ct) is not null)
        {
            acknowledgedReadings.Add(item.ClientUuid);
            return null;
        }

        var cycle = item.BillingCycleId.HasValue
            ? await _billingCycleRepository.GetByIdAsync(item.BillingCycleId.Value, ct)
            : openCycle;

        if (cycle is null)
        {
            return new ApiError(ApplicationErrorCodes.NoActiveBillingCycle, "لا توجد دورة فوترة مفتوحة لتسجيل القراءات.");
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(item.SubscriberId, ct);
        if (subscriber is null)
        {
            return new ApiError(ApplicationErrorCodes.NotFound, $"المشترك غير موجود (المعرف: {item.SubscriberId}).");
        }

        var plan = await _subscriptionPlanRepository.GetByIdAsync(subscriber.SubscriptionPlanId, ct);
        if (plan is null)
        {
            return new ApiError(ApplicationErrorCodes.NotFound, $"خطة الاشتراك غير موجودة (المعرف: {subscriber.SubscriptionPlanId}).");
        }

        var cycleKey = (subscriber.Id, cycle.Id);
        bool isDuplicateInCycle =
            processedCycleReadingsInBatch.Contains(cycleKey) ||
            await _meterReadingRepository.ExistsForSubscriberInCycleAsync(subscriber.Id, cycle.Id, ct);

        decimal? estimatedConsumption = item.EstimatedConsumption;
        if (item.ReadingStatus == ReadingStatus.FaultyMeter && !estimatedConsumption.HasValue)
        {
            var recentConsumptions = await _meterReadingRepository.GetRecentNormalConsumptionsAsync(subscriber.Id, 4, ct);
            estimatedConsumption = recentConsumptions.Count > 0 ? recentConsumptions.Average() : 0m;
        }

        var reading = MeterReading.Create(
            item.ClientUuid,
            station.Id,
            subscriber.Id,
            cycle.Id,
            user.Id,
            item.DeviceId,
            subscriber.LastMeterReading,
            item.CurrentReading,
            item.ReadingStatus,
            estimatedConsumption,
            item.Notes,
            item.ReadAtUtc,
            now);

        await _meterReadingRepository.AddAsync(reading, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        if (isDuplicateInCycle)
        {
            flaggedDuplicateReadings.Add(item.ClientUuid);
            acknowledgedReadings.Add(item.ClientUuid);
            return null;
        }

        processedCycleReadingsInBatch.Add(cycleKey);

        var tariffResult = _tariffResolver
            .Resolve(plan.PlanType)
            .Calculate(new TariffCalculationInput(plan, cycle.LockedKwhPrice, reading.Consumption, reading.ReadingStatus));

        var invoice = Invoice.Create(
            station.Id,
            subscriber.Id,
            reading.Id,
            cycle.Id,
            tariffResult.AppliedUnitPrice,
            tariffResult.ConsumptionAmount,
            tariffResult.FixedFees,
            tariffResult.TotalInvoiceAmount,
            now);

        await _invoiceRepository.AddAsync(invoice, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        if (invoice.TotalInvoiceAmount > 0L)
        {
            var ledgerEntry = subscriber.ApplyLedgerMovement(
                LedgerEntryType.WeeklyInvoiceDebit,
                invoice.TotalInvoiceAmount,
                invoice.Id,
                user.Id,
                $"فاتورة دورة {cycle.CycleName}",
                now);

            await _ledgerRepository.AddAsync(ledgerEntry, ct);
        }

        if (reading.ReadingStatus == ReadingStatus.Normal)
        {
            subscriber.UpdateLastMeterReading(reading.CurrentReading, now);
        }

        acknowledgedReadings.Add(item.ClientUuid);
        return null;
    }

    private async Task<ApiError?> ProcessPaymentAsync(
        SyncPaymentItem item,
        User user,
        Station station,
        DateTime now,
        List<Guid> acknowledgedPayments,
        CancellationToken ct)
    {
        if (await _paymentRepository.GetByClientReceiptUuidAsync(item.ClientReceiptUuid, ct) is not null)
        {
            acknowledgedPayments.Add(item.ClientReceiptUuid);
            return null;
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(item.SubscriberId, ct);
        if (subscriber is null)
        {
            return new ApiError(ApplicationErrorCodes.NotFound, $"المشترك غير موجود (المعرف: {item.SubscriberId}).");
        }

        var payment = Payment.Create(
            item.ClientReceiptUuid,
            item.LocalReceiptCode,
            station.Id,
            subscriber.Id,
            user.Id,
            item.DeviceId,
            item.AmountPaid,
            item.PrintCount,
            item.CollectedAtUtc,
            now);

        await _paymentRepository.AddAsync(payment, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        var ledgerEntry = subscriber.ApplyLedgerMovement(
            LedgerEntryType.PaymentCredit,
            -payment.AmountPaid,
            payment.Id,
            user.Id,
            $"سند قبض رقم {payment.LocalReceiptCode}",
            now);

        await _ledgerRepository.AddAsync(ledgerEntry, ct);
        acknowledgedPayments.Add(item.ClientReceiptUuid);
        return null;
    }
}
