using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Common.Utilities;
using PowerStation.Application.Features.Billing;
using PowerStation.Application.Features.Sms;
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
    private readonly ISubscriberPhoneHistoryRepository _phoneHistoryRepository;
    private readonly IMeterReplacementRepository _meterReplacementRepository;
    private readonly IInvoiceRepository _invoiceRepository;
    private readonly IPaymentRepository _paymentRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly ITariffCalculatorResolver _tariffResolver;
    private readonly ConsumptionAnomalyDetector _anomalyDetector;
    private readonly ISmsOutboxRepository? _smsOutboxRepository;
    private readonly SmsTemplateBuilder _smsTemplateBuilder;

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
        ISubscriberPhoneHistoryRepository phoneHistoryRepository,
        IMeterReplacementRepository meterReplacementRepository,
        IInvoiceRepository invoiceRepository,
        IPaymentRepository paymentRepository,
        ILedgerRepository ledgerRepository,
        ITariffCalculatorResolver tariffResolver,
        ConsumptionAnomalyDetector anomalyDetector,
        ISmsOutboxRepository? smsOutboxRepository = null,
        SmsTemplateBuilder? smsTemplateBuilder = null)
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
        _phoneHistoryRepository = phoneHistoryRepository;
        _meterReplacementRepository = meterReplacementRepository;
        _invoiceRepository = invoiceRepository;
        _paymentRepository = paymentRepository;
        _ledgerRepository = ledgerRepository;
        _tariffResolver = tariffResolver;
        _anomalyDetector = anomalyDetector;
        _smsOutboxRepository = smsOutboxRepository;
        _smsTemplateBuilder = smsTemplateBuilder ?? new SmsTemplateBuilder();
    }

    public async Task<Result<SyncPushResult>> HandleAsync(SyncPushCommand command, CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);

        DateTime now = _dateTimeProvider.UtcNow;
        var phoneUpdates = command.PhoneUpdates ?? [];
        var meterReplacements = command.MeterReplacements ?? [];

        var eligibility = await ValidateSyncEligibilityAsync(
            now,
            hasNewOperationalItems: command.Readings.Count > 0 || phoneUpdates.Count > 0 || meterReplacements.Count > 0,
            hasPayments: command.Payments.Count > 0,
            ct);
        if (eligibility.IsFailure)
        {
            return Result<SyncPushResult>.Failure(eligibility.Error!);
        }

        var (user, station) = eligibility.Value;

        var acknowledgedReadings = new List<Guid>(command.Readings.Count);
        var acknowledgedPayments = new List<Guid>(command.Payments.Count);
        var flaggedDuplicateReadings = new List<Guid>();
        var acknowledgedPhoneUpdates = new List<Guid>(phoneUpdates.Count);
        var stalePhoneUpdates = new List<Guid>();
        var acknowledgedMeterReplacements = new List<Guid>(meterReplacements.Count);
        var flaggedAnomalyReadings = new List<Guid>();
        var processedCycleReadingsInBatch = new HashSet<(long SubscriberId, long BillingCycleId)>();

        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            // Step 2 (AGENTS.md §7.4): Process phoneUpdates (LWW via ChangedAtUtc)
            foreach (var phoneItem in phoneUpdates.OrderBy(p => p.ChangedAtUtc))
            {
                var phoneError = await ProcessPhoneUpdateAsync(
                    phoneItem,
                    user,
                    station,
                    now,
                    acknowledgedPhoneUpdates,
                    stalePhoneUpdates,
                    ct);

                if (phoneError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(phoneError);
                }
            }

            // Step 3 (AGENTS.md §7.4): Process meterReplacements BEFORE readings in the same batch
            foreach (var replacementItem in meterReplacements.OrderBy(m => m.ReplacedAtUtc))
            {
                var replacementError = await ProcessMeterReplacementAsync(
                    replacementItem,
                    user,
                    station,
                    now,
                    acknowledgedMeterReplacements,
                    ct);

                if (replacementError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(replacementError);
                }
            }

            // Step 4 (AGENTS.md §7.4): Process readings + anomaly detection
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
                    flaggedAnomalyReadings,
                    ct);

                if (readingError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(readingError);
                }
            }

            // Step 5 (AGENTS.md §7.4): Process payments
            foreach (var item in command.Payments.OrderBy(p => p.CollectedAtUtc))
            {
                var paymentError = await ProcessPaymentAsync(item, user, station, now, acknowledgedPayments, ct);
                if (paymentError is not null)
                {
                    await _unitOfWork.RollbackTransactionAsync(ct);
                    return Result<SyncPushResult>.Failure(paymentError);
                }
            }

            // Step 6 & 7 (AGENTS.md §7.4): Stamp LastSyncAt and commit ACID transaction
            user.RecordSync(now);
            await _unitOfWork.SaveChangesAsync(ct);
            await _unitOfWork.CommitTransactionAsync(ct);

            return Result<SyncPushResult>.Success(new SyncPushResult(
                acknowledgedReadings,
                acknowledgedPayments,
                flaggedDuplicateReadings,
                now,
                acknowledgedPhoneUpdates,
                stalePhoneUpdates,
                acknowledgedMeterReplacements,
                flaggedAnomalyReadings));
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
        bool hasNewOperationalItems,
        bool hasPayments,
        CancellationToken ct)
    {
        var user = await _userRepository.GetByIdAsync(_tenantProvider.UserId, ct);
        if (user is null || !user.IsActive)
        {
            return Result<(User, Station)>.Failure(ApplicationErrorCodes.UserInactive, "حساب المستخدم غير نشط.");
        }

        var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
        if (station is null)
        {
            return Result<(User, Station)>.Failure(ApplicationErrorCodes.StationInactive, "المحطة غير موجودة.");
        }

        // Fair Licensing: when Expired or Suspended, block new readings/phone/meter updates
        // while ALWAYS allowing pending offline Payments to sync so street cash receipts are never stranded.
        if (!station.CanAcceptNewOperations(now) && (hasNewOperationalItems || !hasPayments))
        {
            var licenseError = LicenseGuard.CheckNewOperations(station, now)!;
            return Result<(User, Station)>.Failure(licenseError);
        }

        return Result<(User, Station)>.Success((user, station));
    }

    private async Task<ApiError?> ProcessPhoneUpdateAsync(
        SyncPhoneUpdateItem item,
        User user,
        Station station,
        DateTime now,
        List<Guid> acknowledgedPhoneUpdates,
        List<Guid> stalePhoneUpdates,
        CancellationToken ct)
    {
        if (await _phoneHistoryRepository.GetByClientUuidAsync(item.ClientUuid, ct) is not null)
        {
            acknowledgedPhoneUpdates.Add(item.ClientUuid);
            return null;
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(item.SubscriberId, ct);
        if (subscriber is null)
        {
            return new ApiError(ApplicationErrorCodes.NotFound, $"المشترك غير موجود (المعرف: {item.SubscriberId}).");
        }

        if (!YemeniDataNormalizer.IsValidYemeniPhone(item.NewPhone))
        {
            return new ApiError(
                ApplicationErrorCodes.ValidationFailed,
                "رقم الهاتف الجديد غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).");
        }

        string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(item.NewPhone);
        string oldPhone = subscriber.Phone;

        bool applied = subscriber.UpdatePhone(normalizedPhone, item.ChangedAtUtc, now);
        if (!applied)
        {
            stalePhoneUpdates.Add(item.ClientUuid);
            acknowledgedPhoneUpdates.Add(item.ClientUuid);
            return null;
        }

        var history = SubscriberPhoneHistory.Create(
            item.ClientUuid,
            station.Id,
            subscriber.Id,
            oldPhone,
            normalizedPhone,
            user.Id,
            item.DeviceId,
            item.Reason,
            item.ChangedAtUtc,
            now);

        await _phoneHistoryRepository.AddAsync(history, ct);

        if (_smsOutboxRepository is not null)
        {
            await _smsOutboxRepository.ReroutePendingRecipientPhoneAsync(
                station.Id,
                subscriber.Id,
                normalizedPhone,
                ct);

            if (station.IsSmsEnabled)
            {
                await EnqueuePhoneChangeSmsAlertsAsync(
                    station,
                    subscriber,
                    oldPhone,
                    normalizedPhone,
                    item.ClientUuid,
                    now,
                    ct);
            }
        }

        await _unitOfWork.SaveChangesAsync(ct);

        acknowledgedPhoneUpdates.Add(item.ClientUuid);
        return null;
    }

    private async Task<ApiError?> ProcessMeterReplacementAsync(
        SyncMeterReplacementItem item,
        User user,
        Station station,
        DateTime now,
        List<Guid> acknowledgedMeterReplacements,
        CancellationToken ct)
    {
        if (await _meterReplacementRepository.GetByClientUuidAsync(item.ClientUuid, ct) is not null)
        {
            acknowledgedMeterReplacements.Add(item.ClientUuid);
            return null;
        }

        if (!Enum.IsDefined(item.ReplacementType))
        {
            return new ApiError(
                ApplicationErrorCodes.ValidationFailed,
                "نوع عملية استبدال أو تصفير العداد غير صالح.");
        }

        var subscriber = await _subscriberRepository.GetByIdAsync(item.SubscriberId, ct);
        if (subscriber is null)
        {
            return new ApiError(ApplicationErrorCodes.NotFound, $"المشترك غير موجود (المعرف: {item.SubscriberId}).");
        }

        string normalizedNewMeter;
        if (item.ReplacementType == MeterReplacementType.BurntOrFaulty)
        {
            normalizedNewMeter = YemeniDataNormalizer.NormalizeDigits(item.NewMeterNumber).Trim();
            if (string.IsNullOrWhiteSpace(normalizedNewMeter))
            {
                return new ApiError(
                    ApplicationErrorCodes.ValidationFailed,
                    "رقم العداد الجديد مطلوب عند استبدال عداد تالف أو محترق.");
            }
        }
        else
        {
            string candidate = YemeniDataNormalizer.NormalizeDigits(item.NewMeterNumber).Trim();
            normalizedNewMeter = string.IsNullOrWhiteSpace(candidate)
                ? subscriber.MeterNumber
                : candidate;
        }

        if (!string.Equals(normalizedNewMeter, subscriber.MeterNumber, StringComparison.Ordinal))
        {
            bool exists = await _subscriberRepository.ExistsByMeterNumberAsync(
                station.Id,
                normalizedNewMeter,
                ct);

            if (exists)
            {
                return new ApiError(
                    ApplicationErrorCodes.DuplicateEntry,
                    $"رقم العداد الجديد ({normalizedNewMeter}) مسجل لمشترك آخر في هذه المحطة.");
            }
        }

        var replacement = MeterReplacement.Create(
            item.ClientUuid,
            station.Id,
            subscriber.Id,
            subscriber.MeterNumber,
            normalizedNewMeter,
            item.ReplacementType,
            item.OldMeterFinalReading,
            item.NewMeterInitialReading,
            user.Id,
            item.DeviceId,
            item.Reason,
            item.ReplacedAtUtc,
            now);

        subscriber.ReplaceMeter(replacement.NewMeterNumber, item.NewMeterInitialReading, now);

        await _meterReplacementRepository.AddAsync(replacement, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        acknowledgedMeterReplacements.Add(item.ClientUuid);
        return null;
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
        List<Guid> flaggedAnomalyReadings,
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

        IReadOnlyList<decimal>? recentNormalConsumptions = null;
        if (!isDuplicateInCycle && item.ReadingStatus == ReadingStatus.Normal)
        {
            recentNormalConsumptions = await _meterReadingRepository.GetRecentNormalConsumptionsAsync(subscriber.Id, 4, ct);
        }

        decimal? estimatedConsumption = item.EstimatedConsumption;
        if (item.ReadingStatus == ReadingStatus.FaultyMeter && !estimatedConsumption.HasValue)
        {
            var recentForFaulty = await _meterReadingRepository.GetRecentNormalConsumptionsAsync(subscriber.Id, 4, ct);
            estimatedConsumption = recentForFaulty.Count > 0 ? recentForFaulty.Average() : 0m;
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

        if (isDuplicateInCycle)
        {
            reading.FlagAnomaly(
                ReadingAnomalyType.DuplicateCycleReading,
                "قراءة مكررة لنفس العداد في نفس دورة الفوترة.");

            await _meterReadingRepository.AddAsync(reading, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            flaggedDuplicateReadings.Add(item.ClientUuid);
            flaggedAnomalyReadings.Add(item.ClientUuid);
            acknowledgedReadings.Add(item.ClientUuid);
            return null;
        }

        if (reading.ReadingStatus == ReadingStatus.Normal && recentNormalConsumptions is not null)
        {
            var anomaly = _anomalyDetector.Evaluate(reading.Consumption, recentNormalConsumptions);
            if (anomaly.Type != ReadingAnomalyType.None && anomaly.ArabicNote is not null)
            {
                reading.FlagAnomaly(anomaly.Type, anomaly.ArabicNote);
                flaggedAnomalyReadings.Add(item.ClientUuid);
            }
        }

        await _meterReadingRepository.AddAsync(reading, ct);
        await _unitOfWork.SaveChangesAsync(ct);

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

            if (_smsOutboxRepository is not null &&
                station.IsSmsEnabled &&
                YemeniDataNormalizer.IsValidYemeniPhone(subscriber.Phone))
            {
                string invRefKey = $"inv:{reading.ClientUuid}";
                if (!await _smsOutboxRepository.ExistsByReferenceKeyAsync(station.Id, invRefKey, ct))
                {
                    var sms = SmsOutboxMessage.Create(
                        station.Id,
                        subscriber.Id,
                        YemeniDataNormalizer.NormalizeYemeniPhone(subscriber.Phone),
                        _smsTemplateBuilder.BuildWeeklyInvoice(
                            station.Name,
                            cycle.CycleName,
                            reading.Consumption,
                            invoice.TotalInvoiceAmount,
                            subscriber.CachedBalance),
                        SmsMessageType.WeeklyInvoice,
                        SmsPriority.Normal,
                        invRefKey,
                        now);
                    await _smsOutboxRepository.AddAsync(sms, ct);
                }
            }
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

        if (_smsOutboxRepository is not null &&
            station.IsSmsEnabled &&
            station.CanAcceptNewOperations(now) &&
            YemeniDataNormalizer.IsValidYemeniPhone(subscriber.Phone))
        {
            string payRefKey = $"pay:{payment.ClientReceiptUuid}";
            if (!await _smsOutboxRepository.ExistsByReferenceKeyAsync(station.Id, payRefKey, ct))
            {
                var sms = SmsOutboxMessage.Create(
                    station.Id,
                    subscriber.Id,
                    YemeniDataNormalizer.NormalizeYemeniPhone(subscriber.Phone),
                    _smsTemplateBuilder.BuildPaymentReceipt(
                        station.Name,
                        payment.AmountPaid,
                        payment.LocalReceiptCode,
                        subscriber.CachedBalance),
                    SmsMessageType.PaymentReceipt,
                    SmsPriority.Critical,
                    payRefKey,
                    now);
                await _smsOutboxRepository.AddAsync(sms, ct);
            }
        }

        acknowledgedPayments.Add(item.ClientReceiptUuid);
        return null;
    }

    private async Task EnqueuePhoneChangeSmsAlertsAsync(
        Station station,
        Subscriber subscriber,
        string oldPhone,
        string normalizedNewPhone,
        Guid clientUuid,
        DateTime now,
        CancellationToken ct)
    {
        string newRefKey = $"phone-new:{clientUuid}";
        if (!await _smsOutboxRepository!.ExistsByReferenceKeyAsync(station.Id, newRefKey, ct))
        {
            var confirmMsg = SmsOutboxMessage.Create(
                station.Id,
                subscriber.Id,
                normalizedNewPhone,
                _smsTemplateBuilder.BuildNewPhoneConfirmation(station.Name, subscriber.MeterNumber, normalizedNewPhone),
                SmsMessageType.PhoneChangeAlert,
                SmsPriority.Critical,
                newRefKey,
                now);
            await _smsOutboxRepository.AddAsync(confirmMsg, ct);
        }

        if (station.SendPhoneChangeAlertToOldNumber &&
            YemeniDataNormalizer.IsValidYemeniPhone(oldPhone))
        {
            string normalizedOld = YemeniDataNormalizer.NormalizeYemeniPhone(oldPhone);
            if (!string.Equals(normalizedOld, normalizedNewPhone, StringComparison.Ordinal))
            {
                string oldRefKey = $"phone-old:{clientUuid}";
                if (!await _smsOutboxRepository.ExistsByReferenceKeyAsync(station.Id, oldRefKey, ct))
                {
                    var alertMsg = SmsOutboxMessage.Create(
                        station.Id,
                        subscriber.Id,
                        normalizedOld,
                        _smsTemplateBuilder.BuildOldPhoneSecurityAlert(station.Name, subscriber.MeterNumber, normalizedNewPhone),
                        SmsMessageType.PhoneChangeAlert,
                        SmsPriority.Critical,
                        oldRefKey,
                        now);
                    await _smsOutboxRepository.AddAsync(alertMsg, ct);
                }
            }
        }
    }
}
