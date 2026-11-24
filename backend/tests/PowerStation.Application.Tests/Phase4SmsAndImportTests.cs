using FluentAssertions;
using NSubstitute;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Sms;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.Subscribers.Import;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class Phase4SmsAndImportTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 16, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task ClaimSmsBatchHandler_ShouldClaimOrderedByPriorityAndRefuseWhenGatewayPaused()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var clock = Substitute.For<IDateTimeProvider>();
        var stationRepo = Substitute.For<IStationRepository>();
        var outboxRepo = Substitute.For<ISmsOutboxRepository>();
        var uow = Substitute.For<IUnitOfWork>();

        tenant.StationId.Returns(1L);
        clock.UtcNow.Returns(NowUtc);

        var station = Station.Create(
            "محطة النور", "777000100", "صنعاء", 450L, 500L, 1_500L, 30_000L, 3, null, null,
            NowUtc.AddDays(30), NowUtc.AddMonths(-1)).WithId(1L);
        station.ConfigureSmsSettings(isSmsEnabled: true, sendPhoneChangeAlertToOldNumber: true);

        var normalInvoice = SmsOutboxMessage.Create(
            1L, 10L, "771111111", "فاتورة", SmsMessageType.WeeklyInvoice, SmsPriority.Normal, "inv:1", NowUtc.AddMinutes(-10)).WithId(1L);
        var highWarning = SmsOutboxMessage.Create(
            1L, 11L, "772222222", "إشعار فصل", SmsMessageType.DisconnectionWarning, SmsPriority.High, "disc:1", NowUtc.AddMinutes(-5)).WithId(2L);
        var criticalReceipt = SmsOutboxMessage.Create(
            1L, 12L, "773333333", "سند قبض", SmsMessageType.PaymentReceipt, SmsPriority.Critical, "pay:1", NowUtc.AddMinutes(-1)).WithId(3L);

        var allMessages = new List<SmsOutboxMessage> { normalInvoice, highWarning, criticalReceipt };

        stationRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(station);
        outboxRepo.GetClaimableBatchAsync(1L, Arg.Any<int>(), Arg.Any<DateTime>(), Arg.Any<CancellationToken>())
            .Returns(ci => allMessages
                .Where(m => m.Status == SmsStatus.Pending)
                .OrderBy(m => m.Priority)
                .ThenBy(m => m.CreatedAtUtc)
                .Take(ci.ArgAt<int>(1))
                .ToList());

        var handler = new ClaimSmsBatchHandler(tenant, clock, stationRepo, outboxRepo, uow);

        var claimResult = await handler.HandleAsync(new ClaimSmsBatchCommand(MaxBatchSize: 3));
        claimResult.IsSuccess.Should().BeTrue();
        claimResult.Value!.IsGatewayPaused.Should().BeFalse();
        claimResult.Value!.Messages.Select(m => m.Priority).Should().ContainInOrder(
            SmsPriority.Critical,
            SmsPriority.High,
            SmsPriority.Normal);

        // Simulate paused gateway -> refuses claiming and returns IsGatewayPaused = true
        for (int i = 0; i < 5; i++)
        {
            station.RecordSmsFailure(NowUtc);
        }

        var pausedResult = await handler.HandleAsync(new ClaimSmsBatchCommand(MaxBatchSize: 5));
        pausedResult.IsSuccess.Should().BeTrue();
        pausedResult.Value!.IsGatewayPaused.Should().BeTrue();
        pausedResult.Value!.Messages.Should().BeEmpty();
    }

    [Fact]
    public async Task UpdateSubscriberPhoneHandler_WhenSmsEnabled_ShouldReroutePendingOutboxAndEnqueueAlertsToNewAndOldPhones()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var clock = Substitute.For<IDateTimeProvider>();
        var subRepo = Substitute.For<ISubscriberRepository>();
        var historyRepo = Substitute.For<ISubscriberPhoneHistoryRepository>();
        var stationRepo = Substitute.For<IStationRepository>();
        var outboxRepo = Substitute.For<ISmsOutboxRepository>();
        var uow = Substitute.For<IUnitOfWork>();

        tenant.StationId.Returns(1L);
        tenant.UserId.Returns(2L);
        clock.UtcNow.Returns(NowUtc);

        var station = Station.Create(
            "محطة النور", "777000100", "صنعاء", 450L, 500L, 1_500L, 30_000L, 3, null, null,
            NowUtc.AddDays(30), NowUtc.AddMonths(-1)).WithId(1L);
        station.ConfigureSmsSettings(isSmsEnabled: true, sendPhoneChangeAlertToOldNumber: true);

        var subscriber = Subscriber.Create(
            1L, 1L, 1L, 1, "سالم علي", "سالم علي", "771111222", "M-500", 100m, NowUtc.AddDays(-5)).WithId(10L);

        var pendingInvoiceSms = SmsOutboxMessage.Create(
            1L, 10L, "771111222", "فاتورة سابقة", SmsMessageType.WeeklyInvoice, SmsPriority.Normal, "inv:old", NowUtc.AddMinutes(-5));

        var enqueuedMessages = new List<SmsOutboxMessage>();
        subRepo.GetByIdAsync(10L, Arg.Any<CancellationToken>()).Returns(subscriber);
        subRepo.FindByPhoneAsync(1L, Arg.Any<string>(), Arg.Any<CancellationToken>()).Returns([]);
        stationRepo.GetByIdAsync(1L, Arg.Any<CancellationToken>()).Returns(station);
        outboxRepo.ReroutePendingRecipientPhoneAsync(1L, 10L, "778888999", Arg.Any<CancellationToken>())
            .Returns(_ =>
            {
                pendingInvoiceSms.UpdateRecipientPhone("778888999");
                return 1;
            });
        outboxRepo.AddAsync(Arg.Any<SmsOutboxMessage>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                enqueuedMessages.Add(ci.Arg<SmsOutboxMessage>());
                return Task.CompletedTask;
            });

        var handler = new UpdateSubscriberPhoneHandler(
            tenant, clock, subRepo, historyRepo, uow, stationRepo, outboxRepo, new SmsTemplateBuilder());

        var result = await handler.HandleAsync(new UpdateSubscriberPhoneCommand(
            SubscriberId: 10L,
            NewPhone: "0778888999",
            Reason: "تغيير رقم المشترك"));

        result.IsSuccess.Should().BeTrue();
        pendingInvoiceSms.RecipientPhone.Should().Be("778888999");

        enqueuedMessages.Should().HaveCount(2);
        enqueuedMessages.Should().Contain(m =>
            m.RecipientPhone == "778888999" &&
            m.MessageType == SmsMessageType.PhoneChangeAlert &&
            m.Priority == SmsPriority.Critical);
        enqueuedMessages.Should().Contain(m =>
            m.RecipientPhone == "771111222" &&
            m.MessageType == SmsMessageType.PhoneChangeAlert &&
            m.MessageBody.Contains("إذا لم تطلب ذلك"));
    }

    [Fact]
    public async Task BulkSubscriberImport_PreviewAndCommit_ShouldNormalizeYemeniData_DetectDuplicates_CreateZones_AndPostExactOpeningLedgers()
    {
        var tenant = Substitute.For<ICurrentTenantProvider>();
        var clock = Substitute.For<IDateTimeProvider>();
        var subRepo = Substitute.For<ISubscriberRepository>();
        var zoneRepo = Substitute.For<IZoneRepository>();
        var planRepo = Substitute.For<ISubscriptionPlanRepository>();
        var ledgerRepo = Substitute.For<ILedgerRepository>();
        var uow = Substitute.For<IUnitOfWork>();
        var fileParser = Substitute.For<ISubscriberImportFileParser>();

        tenant.StationId.Returns(1L);
        tenant.UserId.Returns(1L);
        tenant.Role.Returns(UserRole.Admin);
        clock.UtcNow.Returns(NowUtc);

        var existingZone = Zone.Create(1L, "حارة النصر", 1).WithId(1L);
        var defaultPlan = SubscriptionPlan.CreateStandardUnified(1L, "التعرفة الموحدة", 500L, 1_500L).WithId(1L);
        var existingSub = Subscriber.Create(1L, 1L, 1L, 1, "مشترك قديم", "مشترك قديم", "771000001", "M-EXIST", 50m, NowUtc).WithId(5L);

        subRepo.GetAllByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([existingSub]);
        zoneRepo.GetAllByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([existingZone]);
        planRepo.GetAllByStationAsync(1L, Arg.Any<CancellationToken>()).Returns([defaultPlan]);

        long nextId = 100;
        zoneRepo.AddAsync(Arg.Any<Zone>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                ci.Arg<Zone>().WithId(nextId++);
                return Task.CompletedTask;
            });

        IReadOnlyList<Subscriber>? insertedSubscribers = null;
        subRepo.AddRangeAsync(Arg.Any<IReadOnlyList<Subscriber>>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                insertedSubscribers = ci.Arg<IReadOnlyList<Subscriber>>();
                foreach (var s in insertedSubscribers)
                {
                    s.WithId(nextId++);
                }
                return Task.CompletedTask;
            });

        IReadOnlyList<LedgerEntry>? insertedLedgers = null;
        ledgerRepo.AddRangeAsync(Arg.Any<IReadOnlyList<LedgerEntry>>(), Arg.Any<CancellationToken>())
            .Returns(ci =>
            {
                insertedLedgers = ci.Arg<IReadOnlyList<LedgerEntry>>();
                return Task.CompletedTask;
            });

        // 1. Preview mixed rows (1 valid + 1 duplicate in DB + 1 duplicate in file + 1 invalid decimal balance)
        IReadOnlyList<RawSubscriberImportRow> mixedRows =
        [
            new RawSubscriberImportRow(2, "أَحْمَدُ عَلِي", "+967771234567", "M-201", "حارة الوحدة", null, "١٢٠.٥", "١٤٠٩١", null),
            new RawSubscriberImportRow(3, "مكرر بالمحطة", "0772222333", "M-EXIST", "حارة النصر", null, "10", "0", null),
            new RawSubscriberImportRow(4, "مكرر بالملف", "0773333444", "M-201", "حارة الوحدة", null, "10", "0", null),
            new RawSubscriberImportRow(5, "رصيد كسري", "0774444555", "M-205", "حارة الوحدة", null, "10", "150.75", null)
        ];

        fileParser.ParseAsync(Arg.Any<Stream>(), "mixed.xlsx", Arg.Any<CancellationToken>())
            .Returns(Result<IReadOnlyList<RawSubscriberImportRow>>.Success(mixedRows));

        var previewHandler = new PreviewSubscriberImportHandler(tenant, fileParser, subRepo, zoneRepo, planRepo);
        await using var previewStream = new MemoryStream([1]);
        var previewResult = await previewHandler.HandleAsync(previewStream, "mixed.xlsx");

        previewResult.IsSuccess.Should().BeTrue();
        previewResult.Value!.TotalRows.Should().Be(4);
        previewResult.Value!.ValidCount.Should().Be(1);
        previewResult.Value!.InvalidCount.Should().Be(3);
        previewResult.Value!.NewZonesToCreate.Should().ContainSingle().Which.Should().Be("حارة الوحدة");

        // Strict all-or-nothing Commit rejects the mixed file with ZERO DB writes
        var commitHandler = new CommitSubscriberImportHandler(
            tenant, clock, fileParser, subRepo, zoneRepo, planRepo, ledgerRepo, uow);
        await using var badCommitStream = new MemoryStream([1]);
        var rejectedCommit = await commitHandler.HandleAsync(new CommitSubscriberImportCommand(badCommitStream, "mixed.xlsx"));
        rejectedCommit.IsFailure.Should().BeTrue();
        rejectedCommit.Error!.Code.Should().Be(ApplicationErrorCodes.ValidationFailed);
        await uow.DidNotReceive().BeginTransactionAsync(Arg.Any<CancellationToken>());

        // 2. Commit clean rows with Eastern digits, positive debt & negative advance credit
        IReadOnlyList<RawSubscriberImportRow> cleanRows =
        [
            new RawSubscriberImportRow(2, "إبراهيم القاضي", "00967775111222", "M-301", "حارة الوحدة", null, "٢٠٠", "14091", null),
            new RawSubscriberImportRow(3, "فاطمة الزبيري", "٠٧٣٤٥٥٥٦٦٦", "M-302", "حارة النصر", null, "٠", "-2500", null),
            new RawSubscriberImportRow(4, "خالد بدون رصيد", "711222333", "M-303", "حارة الوحدة", null, "15", "0", null)
        ];

        fileParser.ParseAsync(Arg.Any<Stream>(), "clean.csv", Arg.Any<CancellationToken>())
            .Returns(Result<IReadOnlyList<RawSubscriberImportRow>>.Success(cleanRows));

        await using var cleanStream = new MemoryStream([1]);
        var commitResult = await commitHandler.HandleAsync(new CommitSubscriberImportCommand(cleanStream, "clean.csv"));

        commitResult.IsSuccess.Should().BeTrue();
        commitResult.Value!.ImportedCount.Should().Be(3);
        commitResult.Value!.CreatedZonesCount.Should().Be(1);
        commitResult.Value!.OpeningLedgerEntriesCount.Should().Be(2);

        insertedSubscribers.Should().NotBeNull();
        insertedSubscribers![0].NormalizedName.Should().Be("ابراهيم القاضي");
        insertedSubscribers[0].Phone.Should().Be("775111222");
        insertedSubscribers[0].LastMeterReading.Should().Be(200m);
        insertedSubscribers[0].CachedBalance.Should().Be(14_091L);

        insertedSubscribers[1].Phone.Should().Be("734555666");
        insertedSubscribers[1].CachedBalance.Should().Be(-2_500L);

        insertedLedgers.Should().HaveCount(2);
    }
}
