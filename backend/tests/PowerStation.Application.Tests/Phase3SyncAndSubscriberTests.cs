using FluentAssertions;
using NSubstitute;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Features.Billing;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.Sync;
using PowerStation.Application.Tariffs;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class Phase3SyncAndSubscriberTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 14, 0, 0, DateTimeKind.Utc);

    private readonly ICurrentTenantProvider _tenantProvider = Substitute.For<ICurrentTenantProvider>();
    private readonly IDateTimeProvider _dateTimeProvider = Substitute.For<IDateTimeProvider>();
    private readonly IUnitOfWork _unitOfWork = Substitute.For<IUnitOfWork>();
    private readonly IStationRepository _stationRepo = Substitute.For<IStationRepository>();
    private readonly IUserRepository _userRepo = Substitute.For<IUserRepository>();
    private readonly IBillingCycleRepository _cycleRepo = Substitute.For<IBillingCycleRepository>();
    private readonly ISubscriberRepository _subscriberRepo = Substitute.For<ISubscriberRepository>();
    private readonly ISubscriptionPlanRepository _planRepo = Substitute.For<ISubscriptionPlanRepository>();
    private readonly IMeterReadingRepository _readingRepo = Substitute.For<IMeterReadingRepository>();
    private readonly ISubscriberPhoneHistoryRepository _phoneHistoryRepo = Substitute.For<ISubscriberPhoneHistoryRepository>();
    private readonly IMeterReplacementRepository _meterReplacementRepo = Substitute.For<IMeterReplacementRepository>();
    private readonly IInvoiceRepository _invoiceRepo = Substitute.For<IInvoiceRepository>();
    private readonly IPaymentRepository _paymentRepo = Substitute.For<IPaymentRepository>();
    private readonly ILedgerRepository _ledgerRepo = Substitute.For<ILedgerRepository>();
    private readonly ConsumptionAnomalyDetector _anomalyDetector = new();
    private readonly TariffCalculatorResolver _tariffResolver = new(
    [
        new StandardUnifiedKwhCalculator(),
        new FixedFlatRateCalculator(),
        new CustomKwhRateCalculator(),
        new ExemptOrSubsidizedCalculator()
    ]);

    private long _nextId = 500;

    public Phase3SyncAndSubscriberTests()
    {
        _tenantProvider.StationId.Returns(1L);
        _tenantProvider.UserId.Returns(3L);
        _tenantProvider.Role.Returns(UserRole.Employee);
        _tenantProvider.IsAuthenticated.Returns(true);
        _dateTimeProvider.UtcNow.Returns(NowUtc);

        _readingRepo.AddAsync(Arg.Any<MeterReading>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                ci.Arg<MeterReading>().WithId(_nextId++);
                return Task.CompletedTask;
            });

        _invoiceRepo.AddAsync(Arg.Any<Invoice>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                ci.Arg<Invoice>().WithId(_nextId++);
                return Task.CompletedTask;
            });
    }

    private SyncPushHandler CreateSyncHandler() => new(
        _tenantProvider,
        _dateTimeProvider,
        _unitOfWork,
        _stationRepo,
        _userRepo,
        _cycleRepo,
        _subscriberRepo,
        _planRepo,
        _readingRepo,
        _phoneHistoryRepo,
        _meterReplacementRepo,
        _invoiceRepo,
        _paymentRepo,
        _ledgerRepo,
        _tariffResolver,
        _anomalyDetector);

    private Subscriber SetupGraph(decimal initialReading = 100m)
    {
        var station = Station.Create(
            "محطة النور", "777000111", "صنعاء", 450L, 500L, 1_500L, 30_000L, 3, null, null,
            NowUtc.AddDays(30), NowUtc.AddMonths(-1)).WithId(1L);
        var user = User.Create(1L, "أحمد المحصل", "771234567", "hash", UserRole.Employee, NowUtc.AddMonths(-1)).WithId(3L);
        var cycle = BillingCycle.Open(1L, "الأسبوع 48", 450L, NowUtc.AddDays(-2)).WithId(5L);
        var plan = SubscriptionPlan.CreateStandardUnified(1L, "الموحدة", 500L, 1_500L).WithId(1L);
        var subscriber = Subscriber.Create(
            1L, 1L, 1L, 1, "سالم علي", "سالم علي", "777111222", "M-100", initialReading, NowUtc.AddMonths(-1)).WithId(10L);

        _stationRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(station);
        _userRepo.GetByIdAsync(3L, Arg.Any<CancellationToken>()).Returns(user);
        _cycleRepo.GetOpenCycleAsync(1L, Arg.Any<CancellationToken>()).Returns(cycle);
        _cycleRepo.GetByIdAsync(5L, Arg.Any<CancellationToken>()).Returns(cycle);
        _planRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(plan);
        _subscriberRepo.GetByIdAsync(10L, Arg.Any<CancellationToken>()).Returns(subscriber);

        return subscriber;
    }

    [Fact]
    public async Task SyncPush_LwwPhoneUpdates_ShouldRejectStaleTimestampWithoutFailingBatch()
    {
        var subscriber = SetupGraph();
        // Office already updated subscriber's phone 10 minutes ago
        subscriber.UpdatePhone("778888888", NowUtc.AddMinutes(-10), NowUtc.AddMinutes(-10));

        var staleUuid = Guid.NewGuid();
        var newerUuid = Guid.NewGuid();

        // Collector pushes an older offline change (-30 min) and a newer change (-2 min)
        var command = new SyncPushCommand(
            Readings: [],
            Payments: [],
            PhoneUpdates:
            [
                new SyncPhoneUpdateItem(staleUuid, 10L, "0773333333", "تغيير قديم بالميدان", "DEV-1", NowUtc.AddMinutes(-30)),
                new SyncPhoneUpdateItem(newerUuid, 10L, "00967779999999", "تأكيد الرقم الحديث", "DEV-1", NowUtc.AddMinutes(-2))
            ]);

        var result = await CreateSyncHandler().HandleAsync(command);

        result.IsSuccess.Should().BeTrue();
        result.Value!.AcknowledgedPhoneUpdateUuids.Should().BeEquivalentTo([staleUuid, newerUuid]);
        result.Value!.StalePhoneUpdateUuids.Should().ContainSingle().Which.Should().Be(staleUuid);

        subscriber.Phone.Should().Be("779999999");
        subscriber.PreviousPhone.Should().Be("778888888");
        await _phoneHistoryRepo.Received(1).AddAsync(Arg.Any<SubscriberPhoneHistory>(), Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task SyncPush_MeterRollover9980To0000_FollowedByReading0045InSameBatch_ShouldSucceedAndBillExactAmount()
    {
        // Subscriber was at 9980 kWh before meter rolled over past 9999 -> 0000
        var subscriber = SetupGraph(initialReading: 9980m);
        _readingRepo.GetRecentNormalConsumptionsAsync(10L, 4, Arg.Any<CancellationToken>())
            .Returns([40m, 42m, 44m]);

        var rolloverUuid = Guid.NewGuid();
        var readingUuid = Guid.NewGuid();

        var command = new SyncPushCommand(
            Readings:
            [
                new SyncReadingItem(readingUuid, 10L, 5L, "DEV-1", 45m, ReadingStatus.Normal, null, null, NowUtc.AddMinutes(-5))
            ],
            Payments: [],
            MeterReplacements:
            [
                new SyncMeterReplacementItem(
                    rolloverUuid,
                    10L,
                    MeterReplacementType.Rollover9999To0000,
                    null,
                    9980m,
                    0m,
                    "اكتمال دورة العداد 9999 إلى 0000",
                    "DEV-1",
                    NowUtc.AddMinutes(-6))
            ]);

        var result = await CreateSyncHandler().HandleAsync(command);

        result.IsSuccess.Should().BeTrue();
        result.Value!.AcknowledgedMeterReplacementUuids.Should().ContainSingle().Which.Should().Be(rolloverUuid);
        result.Value!.AcknowledgedReadingUuids.Should().ContainSingle().Which.Should().Be(readingUuid);

        // Consumption = 45 - 0 = 45 kWh; Invoice = (45 * 450) + 500 = 20,750 YER exact
        subscriber.LastMeterReading.Should().Be(45m);
        subscriber.CachedBalance.Should().Be(20_750L);
    }

    [Fact]
    public async Task SyncPush_WhenReadingHasSharpSpike_ShouldFlagAnomalyAndIncludeInResult()
    {
        SetupGraph(initialReading: 200m);
        // Historical baseline = 25 kWh; new reading = 280 -> consumption = 80 kWh (>= 50 and delta 55 >= 15)
        _readingRepo.GetRecentNormalConsumptionsAsync(10L, 4, Arg.Any<CancellationToken>())
            .Returns([24m, 26m, 25m, 25m]);

        MeterReading? capturedReading = null;
        _readingRepo.AddAsync(Arg.Any<MeterReading>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                capturedReading = ci.Arg<MeterReading>().WithId(_nextId++);
                return Task.CompletedTask;
            });

        var readingUuid = Guid.NewGuid();
        var command = new SyncPushCommand(
            Readings:
            [
                new SyncReadingItem(readingUuid, 10L, 5L, "DEV-1", 280m, ReadingStatus.Normal, null, null, NowUtc.AddMinutes(-2))
            ],
            Payments: []);

        var result = await CreateSyncHandler().HandleAsync(command);

        result.IsSuccess.Should().BeTrue();
        result.Value!.FlaggedAnomalyReadingUuids.Should().ContainSingle().Which.Should().Be(readingUuid);
        capturedReading.Should().NotBeNull();
        capturedReading!.AnomalyType.Should().Be(ReadingAnomalyType.SharpSpike);
    }

    [Fact]
    public async Task UpdateSubscriberPhoneHandler_WhenPhoneAlreadyUsedOnShopMeter_ShouldAllowAndReturnSharedWarning()
    {
        var houseSub = Subscriber.Create(1L, 1L, 1L, 1, "عبدالله التاجر - منزل", "عبدالله التاجر منزل", "771000111", "M-HOUSE", 50m, NowUtc).WithId(10L);
        var shopSub = Subscriber.Create(1L, 1L, 1L, 2, "عبدالله التاجر - محل", "عبدالله التاجر محل", "777555666", "M-SHOP", 120m, NowUtc).WithId(11L);

        _subscriberRepo.GetByIdAsync(10L, Arg.Any<CancellationToken>()).Returns(houseSub);
        _subscriberRepo.FindByPhoneAsync(1L, "777555666", Arg.Any<CancellationToken>()).Returns([shopSub]);

        var handler = new UpdateSubscriberPhoneHandler(
            _tenantProvider,
            _dateTimeProvider,
            _subscriberRepo,
            _phoneHistoryRepo,
            _unitOfWork);

        var result = await handler.HandleAsync(new UpdateSubscriberPhoneCommand(
            SubscriberId: 10L,
            NewPhone: "٠٧٧٧٥٥٥٦٦٦",
            Reason: "توحيد رقم المالك للمنزل والمحل"));

        result.IsSuccess.Should().BeTrue();
        result.Value!.Updated.Should().BeTrue();
        result.Value!.CurrentPhone.Should().Be("777555666");
        result.Value!.PreviousPhone.Should().Be("771000111");
        result.Value!.SharedWithOtherMeters.Should().ContainSingle()
            .Which.MeterNumber.Should().Be("M-SHOP");
    }
}
