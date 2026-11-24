using FluentAssertions;
using NSubstitute;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Billing;
using PowerStation.Application.Features.Sync;
using PowerStation.Application.Tariffs;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class SyncPushHandlerTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 12, 0, 0, DateTimeKind.Utc);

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

    private long _nextId = 100;

    public SyncPushHandlerTests()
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

        _paymentRepo.AddAsync(Arg.Any<Payment>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                ci.Arg<Payment>().WithId(_nextId++);
                return Task.CompletedTask;
            });
    }

    private SyncPushHandler CreateHandler() => new(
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

    private (Station Station, User User, BillingCycle Cycle, SubscriptionPlan Plan, Subscriber Subscriber) SetupValidGraph(
        DateTime? licenseExpiryUtc = null)
    {
        var station = Station.Create(
            "محطة النور", "777000111", "صنعاء", 450L, 500L, 1_500L, 30_000L, 3, null, null,
            licenseExpiryUtc ?? NowUtc.AddDays(30), NowUtc.AddMonths(-1)).WithId(1L);

        var user = User.Create(1L, "أحمد المحصل", "771234567", "hash", UserRole.Employee, NowUtc.AddMonths(-1)).WithId(3L);
        var cycle = BillingCycle.Open(1L, "الأسبوع 47", 450L, NowUtc.AddDays(-2)).WithId(5L);
        var plan = SubscriptionPlan.CreateStandardUnified(1L, "الموحدة", 500L, 1_500L).WithId(1L);
        var subscriber = Subscriber.Create(1L, 1L, 1L, 1, "سالم علي", "سالم علي", "777111222", "M-100", 100m, NowUtc.AddMonths(-1)).WithId(10L);

        _stationRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(station);
        _userRepo.GetByIdAsync(3L, Arg.Any<CancellationToken>()).Returns(user);
        _cycleRepo.GetOpenCycleAsync(1L, Arg.Any<CancellationToken>()).Returns(cycle);
        _cycleRepo.GetByIdAsync(5L, Arg.Any<CancellationToken>()).Returns(cycle);
        _planRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(plan);
        _subscriberRepo.GetByIdAsync(10L, Arg.Any<CancellationToken>()).Returns(subscriber);

        return (station, user, cycle, plan, subscriber);
    }

    [Fact]
    public async Task HandleAsync_ReplayingSameBatchThreeTimes_ShouldBeIdempotentWithZeroDuplicates()
    {
        var (_, _, _, _, subscriber) = SetupValidGraph();
        var readingUuid = Guid.NewGuid();
        var paymentUuid = Guid.NewGuid();

        MeterReading? storedReading = null;
        Payment? storedPayment = null;

        _readingRepo.GetByClientUuidAsync(readingUuid, Arg.Any<CancellationToken>())
            .Returns(_ => storedReading);
        _readingRepo.AddAsync(Arg.Any<MeterReading>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                storedReading = ci.Arg<MeterReading>().WithId(_nextId++);
                return Task.CompletedTask;
            });

        _paymentRepo.GetByClientReceiptUuidAsync(paymentUuid, Arg.Any<CancellationToken>())
            .Returns(_ => storedPayment);
        _paymentRepo.AddAsync(Arg.Any<Payment>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                storedPayment = ci.Arg<Payment>().WithId(_nextId++);
                return Task.CompletedTask;
            });

        var command = new SyncPushCommand(
            Readings: [new SyncReadingItem(readingUuid, 10L, null, "DEV-1", 110m, ReadingStatus.Normal, null, null, NowUtc.AddMinutes(-10))],
            Payments: [new SyncPaymentItem(paymentUuid, "U3-A1-00001", 10L, "DEV-1", 3_000L, 1, NowUtc.AddMinutes(-5))]);

        var handler = CreateHandler();

        for (int i = 0; i < 3; i++)
        {
            var result = await handler.HandleAsync(command);
            result.IsSuccess.Should().BeTrue();
            result.Value!.AcknowledgedReadingUuids.Should().ContainSingle().Which.Should().Be(readingUuid);
            result.Value!.AcknowledgedPaymentUuids.Should().ContainSingle().Which.Should().Be(paymentUuid);
        }

        // Invoice = (10 * 450) + 500 = 5,000; Payment = -3,000 -> Balance = 2,000 (applied ONCE)
        subscriber.CachedBalance.Should().Be(2_000L);
        await _invoiceRepo.Received(1).AddAsync(Arg.Any<Invoice>(), Arg.Any<CancellationToken>());
        await _paymentRepo.Received(1).AddAsync(Arg.Any<Payment>(), Arg.Any<CancellationToken>());
        await _ledgerRepo.Received(2).AddAsync(Arg.Any<LedgerEntry>(), Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task HandleAsync_ConcurrentOfflinePayments_ShouldAcceptBothAndCreateCreditBalance()
    {
        var (_, _, _, _, subscriber) = SetupValidGraph();
        // Existing debt of 4,000 YER
        subscriber.ApplyLedgerMovement(LedgerEntryType.OpeningBalance, 4_000L, null, 1L, "رصيد سابق", NowUtc.AddDays(-1));

        var streetPaymentUuid = Guid.NewGuid();
        var officePaymentUuid = Guid.NewGuid();

        var command = new SyncPushCommand(
            Readings: [],
            Payments:
            [
                new SyncPaymentItem(streetPaymentUuid, "U3-A1-00010", 10L, "DEV-STREET", 3_000L, 1, NowUtc.AddMinutes(-10)),
                new SyncPaymentItem(officePaymentUuid, "U2-B1-00004", 10L, "DEV-OFFICE", 2_500L, 1, NowUtc.AddMinutes(-8))
            ]);

        var result = await CreateHandler().HandleAsync(command);

        result.IsSuccess.Should().BeTrue();
        result.Value!.AcknowledgedPaymentUuids.Should().HaveCount(2);
        // 4,000 - 3,000 - 2,500 = -1,500 (credit balance for next week)
        subscriber.CachedBalance.Should().Be(-1_500L);
        await _paymentRepo.Received(2).AddAsync(Arg.Any<Payment>(), Arg.Any<CancellationToken>());
        await _ledgerRepo.Received(2).AddAsync(Arg.Any<LedgerEntry>(), Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task HandleAsync_DuplicateReadingInSameBillingCycle_ShouldFlagWithoutCreatingDuplicateInvoice()
    {
        var (_, _, _, _, subscriber) = SetupValidGraph();
        var firstUuid = Guid.NewGuid();
        var secondUuid = Guid.NewGuid();

        var command = new SyncPushCommand(
            Readings:
            [
                new SyncReadingItem(firstUuid, 10L, 5L, "DEV-1", 110m, ReadingStatus.Normal, null, null, NowUtc.AddMinutes(-20)),
                new SyncReadingItem(secondUuid, 10L, 5L, "DEV-2", 115m, ReadingStatus.Normal, null, null, NowUtc.AddMinutes(-5))
            ],
            Payments: []);

        var result = await CreateHandler().HandleAsync(command);

        result.IsSuccess.Should().BeTrue();
        result.Value!.AcknowledgedReadingUuids.Should().HaveCount(2);
        result.Value!.FlaggedDuplicateReadingUuids.Should().ContainSingle().Which.Should().Be(secondUuid);
        await _invoiceRepo.Received(1).AddAsync(Arg.Any<Invoice>(), Arg.Any<CancellationToken>());
        subscriber.CachedBalance.Should().Be(5_000L); // Only first reading billed
    }

    [Fact]
    public async Task HandleAsync_OnPersistenceError_ShouldRollbackTransaction()
    {
        SetupValidGraph();
        _unitOfWork.SaveChangesAsync(Arg.Any<CancellationToken>())
            .Returns<Task<int>>(_ => throw new InvalidOperationException("SQL connection dropped"));

        var command = new SyncPushCommand(
            Readings: [],
            Payments: [new SyncPaymentItem(Guid.NewGuid(), "U3-A1-00001", 10L, "DEV-1", 1_000L, 1, NowUtc)]);

        var act = () => CreateHandler().HandleAsync(command);

        await act.Should().ThrowAsync<InvalidOperationException>();
        await _unitOfWork.Received(1).BeginTransactionAsync(Arg.Any<CancellationToken>());
        await _unitOfWork.Received(1).RollbackTransactionAsync(Arg.Any<CancellationToken>());
        await _unitOfWork.DidNotReceive().CommitTransactionAsync(Arg.Any<CancellationToken>());
    }

    [Fact]
    public async Task HandleAsync_WhenStationLicenseExpiredBeyondGracePeriod_ShouldRejectWithoutTransaction()
    {
        // Expired 8 days ago (beyond 7-day grace period)
        SetupValidGraph(licenseExpiryUtc: NowUtc.AddDays(-8));

        var result = await CreateHandler().HandleAsync(new SyncPushCommand([], []));

        result.IsFailure.Should().BeTrue();
        result.Error!.Code.Should().Be(ApplicationErrorCodes.StationLicenseExpired);
        await _unitOfWork.DidNotReceive().BeginTransactionAsync(Arg.Any<CancellationToken>());
    }
}
