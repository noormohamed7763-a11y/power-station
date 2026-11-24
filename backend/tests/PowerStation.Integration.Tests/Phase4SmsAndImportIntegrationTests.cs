using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.API.Security;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Sms;
using PowerStation.Application.Features.Subscribers.Import;
using PowerStation.Application.Features.Sync;
using PowerStation.Domain.Enums;
using PowerStation.Infrastructure.Services;

namespace PowerStation.Integration.Tests;

public sealed class Phase4SmsAndImportIntegrationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public Phase4SmsAndImportIntegrationTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task SmsGatewayPriorityQueue_AutoPauseAt5Failures_DashboardAlert_AndTenantIsolation_ShouldWorkEndToEnd()
    {
        using var adminAClient = _factory.CreateClient();
        using var empAClient = _factory.CreateClient();
        using var adminBClient = _factory.CreateClient();
        using var gatewayAClient = _factory.CreateClient();
        using var gatewayBClient = _factory.CreateClient();

        await TestWebApplicationFactory.LoginAsync(adminAClient, "777100001", "AdminA@123");
        await TestWebApplicationFactory.LoginAsync(empAClient, "777100002", "EmpA@123");
        await TestWebApplicationFactory.LoginAsync(adminBClient, "777200001", "AdminB@123");

        // 1. Missing X-Gateway-Key returns HTTP 401 in Unified Arabic JSON Envelope
        var missingKeyResp = await gatewayAClient.PostAsJsonAsync(
            "/api/v1/sms-gateway/claim",
            new ClaimSmsBatchRequest(5));
        missingKeyResp.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
        var missingKeyEnv = await missingKeyResp.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        missingKeyEnv!.Success.Should().BeFalse();
        missingKeyEnv.Error!.Code.Should().Be(GatewayApiKeyAuthFilter.InvalidGatewayKeyCode);

        // 2. Enable SMS & rotate gateway keys on Station A and Station B
        (await adminAClient.PutAsJsonAsync(
            "/api/v1/admin/sms/settings",
            new UpdateSmsSettingsCommand(IsSmsEnabled: true, SendPhoneChangeAlertToOldNumber: true)))
            .EnsureSuccessStatusCode();

        var keyAResp = await adminAClient.PostAsync("/api/v1/admin/sms/gateway-key/rotate", null);
        keyAResp.EnsureSuccessStatusCode();
        string keyA = (await keyAResp.Content.ReadFromJsonAsync<ApiResponse<RotateSmsGatewayKeyResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!.PlaintextApiKey;

        (await adminBClient.PutAsJsonAsync(
            "/api/v1/admin/sms/settings",
            new UpdateSmsSettingsCommand(IsSmsEnabled: true, SendPhoneChangeAlertToOldNumber: true)))
            .EnsureSuccessStatusCode();

        var keyBResp = await adminBClient.PostAsync("/api/v1/admin/sms/gateway-key/rotate", null);
        keyBResp.EnsureSuccessStatusCode();
        string keyB = (await keyBResp.Content.ReadFromJsonAsync<ApiResponse<RotateSmsGatewayKeyResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!.PlaintextApiKey;

        gatewayAClient.DefaultRequestHeaders.Add(GatewayApiKeyAuthFilter.HeaderName, keyA);
        gatewayBClient.DefaultRequestHeaders.Add(GatewayApiKeyAuthFilter.HeaderName, keyB);

        // 3. Employee A pushes a reading (WeeklyInvoice -> Normal priority = 3)
        //    AND a payment (PaymentReceipt -> Critical priority = 1)
        DateTime now = DateTime.UtcNow;
        var pushCmd = new SyncPushCommand(
            Readings:
            [
                new SyncReadingItem(
                    Guid.NewGuid(),
                    _factory.Seeded.SubscriberA1Id,
                    null,
                    "ANDROID-1",
                    120m,
                    ReadingStatus.Normal,
                    null,
                    null,
                    now.AddMinutes(-5))
            ],
            Payments:
            [
                new SyncPaymentItem(
                    Guid.NewGuid(),
                    "U2-SMS-001",
                    _factory.Seeded.SubscriberA1Id,
                    "ANDROID-1",
                    4_000L,
                    1,
                    now.AddMinutes(-2))
            ]);

        (await empAClient.PostAsJsonAsync("/api/v1/sync/push", pushCmd)).EnsureSuccessStatusCode();

        // Also enqueue DisconnectionWarning (High priority = 2) for SubscriberADebtId
        var discResp = await adminAClient.PostAsync("/api/v1/admin/sms/disconnection-warnings", null);
        discResp.EnsureSuccessStatusCode();

        // 4. Multi-Tenant Isolation: Station B gateway key CANNOT claim Station A's outbox messages!
        var claimBResp = await gatewayBClient.PostAsJsonAsync(
            "/api/v1/sms-gateway/claim",
            new ClaimSmsBatchRequest(10));
        claimBResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var claimBData = (await claimBResp.Content.ReadFromJsonAsync<ApiResponse<ClaimSmsBatchResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        claimBData.Messages.Should().BeEmpty();

        // 5. Station A gateway claims all 3 in strict priority order:
        //    Critical (PaymentReceipt) -> High (DisconnectionWarning) -> Normal (WeeklyInvoice)
        var claimAResp = await gatewayAClient.PostAsJsonAsync(
            "/api/v1/sms-gateway/claim",
            new ClaimSmsBatchRequest(10));
        claimAResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var claimAData = (await claimAResp.Content.ReadFromJsonAsync<ApiResponse<ClaimSmsBatchResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        claimAData.Messages.Should().HaveCount(3);
        claimAData.Messages.Select(m => m.MessageType).Should().ContainInOrder(
            SmsMessageType.PaymentReceipt,
            SmsMessageType.DisconnectionWarning,
            SmsMessageType.WeeklyInvoice);

        // Station B cannot ack Station A's message -> 404 NotFound
        var crossTenantAck = await gatewayBClient.PostAsJsonAsync(
            $"/api/v1/sms-gateway/{claimAData.Messages[0].Id}/ack",
            new AcknowledgeSmsRequest(Sent: true));
        crossTenantAck.StatusCode.Should().Be(HttpStatusCode.NotFound);

        // 6. Trigger 5 consecutive failures on Station A -> auto-pauses gateway & surfaces Dashboard alert!
        long targetMsgId = claimAData.Messages[0].Id;
        for (int i = 0; i < 5; i++)
        {
            (await gatewayAClient.PostAsJsonAsync(
                $"/api/v1/sms-gateway/{targetMsgId}/ack",
                new AcknowledgeSmsRequest(Sent: false, ErrorMessage: "نفاد رصيد الباقة")))
                .EnsureSuccessStatusCode();
        }

        var claimWhilePaused = (await (await gatewayAClient.PostAsJsonAsync(
            "/api/v1/sms-gateway/claim",
            new ClaimSmsBatchRequest(5)))
            .Content.ReadFromJsonAsync<ApiResponse<ClaimSmsBatchResultDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        claimWhilePaused.IsGatewayPaused.Should().BeTrue();
        claimWhilePaused.Messages.Should().BeEmpty();

        var dashA = (await (await adminAClient.GetAsync("/api/v1/admin/dashboard"))
            .Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        dashA.SmsStatus.Should().NotBeNull();
        dashA.SmsStatus!.IsGatewayPaused.Should().BeTrue();
        dashA.SmsStatus.ConsecutiveFailures.Should().Be(5);
        dashA.SmsStatus.AlertMessageArabic.Should().Contain("تم إيقاف بوابة الرسائل تلقائياً");

        // Admin resumes gateway and retries failed messages
        (await adminAClient.PostAsync("/api/v1/admin/sms/gateway/resume", null)).EnsureSuccessStatusCode();
        (await adminAClient.PostAsync("/api/v1/admin/sms/retry-failed", null)).EnsureSuccessStatusCode();

        var overview = (await (await adminAClient.GetAsync("/api/v1/admin/sms/overview"))
            .Content.ReadFromJsonAsync<ApiResponse<SmsOutboxOverviewDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        overview.Summary.IsGatewayPaused.Should().BeFalse();
        overview.Summary.FailedCount.Should().Be(0);
    }

    [Fact]
    public async Task BulkSubscriberImport_Template_DryRunPreview_And200SubscriberXlsxCommit_ShouldWorkEndToEnd()
    {
        using var adminAClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(adminAClient, "777100001", "AdminA@123");

        // 1. Download official Excel (.xlsx) template
        var templateResp = await adminAClient.GetAsync("/api/v1/admin/subscribers/import/template?format=xlsx");
        templateResp.StatusCode.Should().Be(HttpStatusCode.OK);
        byte[] templateBytes = await templateResp.Content.ReadAsByteArrayAsync();
        templateBytes.Length.Should().BeGreaterThan(200);

        var pullBefore = (await (await adminAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        int countBefore = pullBefore.Subscribers.Count;

        // 2. Upload mixed invalid/valid file to /preview -> zero DB writes
        byte[] mixedBytes = SubscriberImportFileService.BuildOpenXmlWorkbook(
        [
            ["الاسم الكامل", "رقم الهاتف", "رقم العداد", "المنطقة", "خطة الاشتراك", "القراءة السابقة", "الرصيد الافتتاحي"],
            ["مشترك سليم", "0776000001", "IMP-MIX-1", "حارة الاختبار", "", "10", "2000"],
            ["مشترك مكرر عداد", "0776000002", "MA-101", "حارة الاختبار", "", "10", "0"]
        ]);

        using (var previewForm = BuildMultipartForm(mixedBytes, "mixed.xlsx"))
        {
            var previewResp = await adminAClient.PostAsync("/api/v1/admin/subscribers/import/preview", previewForm);
            previewResp.StatusCode.Should().Be(HttpStatusCode.OK);
            var previewData = (await previewResp.Content.ReadFromJsonAsync<ApiResponse<SubscriberImportPreviewDto>>(
                TestWebApplicationFactory.JsonOptions))!.Data!;
            previewData.ValidCount.Should().Be(1);
            previewData.InvalidCount.Should().Be(1);
        }

        // Verify zero DB writes occurred during preview
        var pullAfterPreview = (await (await adminAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        pullAfterPreview.Subscribers.Count.Should().Be(countBefore);

        // 3. Build a 200-subscriber Excel (.xlsx) file with Arabic names, Eastern digits & opening balances
        var workbookRows = new List<IReadOnlyList<string>>(201)
        {
            new[] { "الاسم الكامل", "رقم الهاتف", "رقم العداد", "المنطقة", "خطة الاشتراك", "القراءة السابقة", "الرصيد الافتتاحي" }
        };

        for (int i = 1; i <= 200; i++)
        {
            string zone = i <= 100 ? "حارة الوحدة الجديدة" : "حارة القادسية الجديدة";
            string phone = $"+96777{i + 5000000:D7}";
            string meter = $"IMP-200-{i:D3}";
            string reading = i % 2 == 0 ? "١٥٠" : "75.5";
            string opening = i <= 50 ? "5000" : "0";
            workbookRows.Add([$"مشترك رقم {i}", phone, meter, zone, "", reading, opening]);
        }

        byte[] valid200Xlsx = SubscriberImportFileService.BuildOpenXmlWorkbook(workbookRows);
        using var commitForm = BuildMultipartForm(valid200Xlsx, "subscribers_200.xlsx");
        var commitResp = await adminAClient.PostAsync("/api/v1/admin/subscribers/import/commit", commitForm);
        commitResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var commitData = (await commitResp.Content.ReadFromJsonAsync<ApiResponse<SubscriberImportCommitResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        commitData.TotalRows.Should().Be(200);
        commitData.ImportedCount.Should().Be(200);
        commitData.CreatedZonesCount.Should().Be(2);
        commitData.OpeningLedgerEntriesCount.Should().Be(50);

        var pullAfterCommit = (await (await adminAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        pullAfterCommit.Subscribers.Count.Should().Be(countBefore + 200);
        pullAfterCommit.Zones.Should().Contain(z => z.Name == "حارة الوحدة الجديدة");
        pullAfterCommit.Zones.Should().Contain(z => z.Name == "حارة القادسية الجديدة");
    }

    private static MultipartFormDataContent BuildMultipartForm(byte[] bytes, string fileName)
    {
        var form = new MultipartFormDataContent();
        var fileContent = new ByteArrayContent(bytes);
        fileContent.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
        form.Add(fileContent, "file", fileName);
        return form;
    }
}
