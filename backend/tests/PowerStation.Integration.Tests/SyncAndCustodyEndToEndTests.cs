using System.Net;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Custody;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.Sync;
using PowerStation.Domain.Enums;

namespace PowerStation.Integration.Tests;

public sealed class SyncAndCustodyEndToEndTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public SyncAndCustodyEndToEndTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task FullFieldSync_Idempotency_Cancellation_Settlement_AndDisconnectionList_ShouldWorkEndToEnd()
    {
        using var empClient = _factory.CreateClient();
        using var adminClient = _factory.CreateClient();

        await TestWebApplicationFactory.LoginAsync(empClient, "777100002", "EmpA@123");
        await TestWebApplicationFactory.LoginAsync(adminClient, "777100001", "AdminA@123");

        DateTime now = DateTime.UtcNow;
        Guid readingUuid = Guid.NewGuid();
        Guid payment1Uuid = Guid.NewGuid();
        Guid payment2Uuid = Guid.NewGuid();

        // 1. Push offline reading (100 -> 131.1 = 31.1 kWh * 437 YER = 13,591 + 500 fixed = 14,091 EXACT YER)
        //    + two payments (6,000 + 4,000 = 10,000 YER collected)
        var pushCommand = new SyncPushCommand(
            Readings:
            [
                new SyncReadingItem(readingUuid, _factory.Seeded.SubscriberA1Id, null, "ANDROID-1", 131.1m, ReadingStatus.Normal, null, null, now.AddMinutes(-10))
            ],
            Payments:
            [
                new SyncPaymentItem(payment1Uuid, "U2-A1-00001", _factory.Seeded.SubscriberA1Id, "ANDROID-1", 6_000L, 1, now.AddMinutes(-8)),
                new SyncPaymentItem(payment2Uuid, "U2-A1-00002", _factory.Seeded.SubscriberA1Id, "ANDROID-1", 4_000L, 1, now.AddMinutes(-5))
            ]);

        var pushResp = await empClient.PostAsJsonAsync("/api/v1/sync/push", pushCommand);
        pushResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var pushResult = (await pushResp.Content.ReadFromJsonAsync<ApiResponse<SyncPushResult>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        pushResult.AcknowledgedReadingUuids.Should().ContainSingle().Which.Should().Be(readingUuid);
        pushResult.AcknowledgedPaymentUuids.Should().HaveCount(2);

        // 2. Replay exact same batch -> idempotent (zero duplicates)
        var replayResp = await empClient.PostAsJsonAsync("/api/v1/sync/push", pushCommand);
        replayResp.StatusCode.Should().Be(HttpStatusCode.OK);

        // 3. Verify exact unrounded ledger: +14,091 - 6,000 - 4,000 = 4,091 YER (3 ledger entries total)
        var ledgerResp = await empClient.GetAsync($"/api/v1/subscribers/{_factory.Seeded.SubscriberA1Id}/ledger");
        ledgerResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var ledger = (await ledgerResp.Content.ReadFromJsonAsync<ApiResponse<PagedResult<LedgerEntryDto>>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        ledger.TotalCount.Should().Be(3);
        ledger.Items[0].BalanceAfter.Should().Be(4_091L);

        // 4. Delta Pull reflects updated CachedBalance (4,091) and LastMeterReading (131.1)
        var pullResp = await empClient.GetAsync($"/api/v1/sync/pull?sinceUtc={Uri.EscapeDataString(now.AddMinutes(-1).ToString("O"))}");
        pullResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var pullData = (await pullResp.Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        pullData.Subscribers.Should().Contain(s =>
            s.Id == _factory.Seeded.SubscriberA1Id &&
            s.CachedBalance == 4_091L &&
            s.LastMeterReading == 131.1m);

        // 5. Employee requests cancellation on payment2 (4,000 YER) -> remains in custody (still 10,000)
        var cancelReqResp = await empClient.PostAsJsonAsync(
            $"/api/v1/payments/{payment2Uuid}/cancel-request",
            new CancelPaymentRequest("خطأ في المبلغ"));
        cancelReqResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var dashBeforeApprove = (await (await adminClient.GetAsync("/api/v1/admin/dashboard"))
            .Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        dashBeforeApprove.TotalUnsettledCustodyAmount.Should().Be(10_000L);
        dashBeforeApprove.PendingCancellations.Should().ContainSingle();
        // Verify dual disconnection criteria includes subADebt (35,000 >= 30,000)
        dashBeforeApprove.DisconnectionList.Should().Contain(d =>
            d.SubscriberId == _factory.Seeded.SubscriberADebtId && d.ExceedsDebtThreshold);

        long pendingPaymentId = dashBeforeApprove.PendingCancellations[0].PaymentId;

        // 6. Admin approves cancellation -> reversal ledger entry posted (+4,000 -> balance 8,091) & custody drops to 6,000
        var approveResp = await adminClient.PostAsync($"/api/v1/admin/payments/{pendingPaymentId}/approve-cancel", null);
        approveResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var ledgerAfterCancel = (await (await empClient.GetAsync($"/api/v1/subscribers/{_factory.Seeded.SubscriberA1Id}/ledger"))
            .Content.ReadFromJsonAsync<ApiResponse<PagedResult<LedgerEntryDto>>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        ledgerAfterCancel.Items[0].EntryType.Should().Be(LedgerEntryType.PaymentReversalDebit);
        ledgerAfterCancel.Items[0].BalanceAfter.Should().Be(8_091L);

        // 7. Admin settles employee custody -> settles remaining 6,000 YER and zeroes employee custody
        var settleResp = await adminClient.PostAsJsonAsync(
            "/api/v1/admin/custody/settle",
            new SettleEmployeeCustodyCommand(_factory.Seeded.EmployeeAId, "تصفية يومية"));
        settleResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var settlement = (await settleResp.Content.ReadFromJsonAsync<ApiResponse<SettlementResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        settlement.TotalCollectedAmount.Should().Be(6_000L);
        settlement.ReceiptsCount.Should().Be(1);

        var dashAfterSettle = (await (await adminClient.GetAsync("/api/v1/admin/dashboard"))
            .Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        dashAfterSettle.TotalUnsettledCustodyAmount.Should().Be(0L);
    }
}
