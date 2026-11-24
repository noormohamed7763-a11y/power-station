using System.Net;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Subscribers;
using PowerStation.Application.Features.Sync;
using PowerStation.Domain.Enums;

namespace PowerStation.Integration.Tests;

public sealed class Phase3FieldHardeningIntegrationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public Phase3FieldHardeningIntegrationTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task DirectPhoneUpdate_SharedMeterWarning_MeterReplacement_SyncPushAnomalies_AndTenantIsolation_ShouldWorkEndToEnd()
    {
        using var adminAClient = _factory.CreateClient();
        using var empAClient = _factory.CreateClient();
        using var adminBClient = _factory.CreateClient();

        await TestWebApplicationFactory.LoginAsync(adminAClient, "777100001", "AdminA@123");
        await TestWebApplicationFactory.LoginAsync(empAClient, "777100002", "EmpA@123");
        await TestWebApplicationFactory.LoginAsync(adminBClient, "777200001", "AdminB@123");

        DateTime baseTime = DateTime.UtcNow;

        // 1. Create a fresh subscriber in Station A with two historical cycles to test Phase 3 end-to-end cleanly
        var pullInit = (await (await empAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        long zoneAId = pullInit.Zones[0].Id;
        long planAId = pullInit.SubscriptionPlans[0].Id;

        var createSubResp = await adminAClient.PostAsJsonAsync(
            "/api/v1/subscribers",
            new CreateSubscriberCommand(zoneAId, planAId, 99, "قاسم الحميري", "773000111", "MA-P3-01", 9940m));
        createSubResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var createdSub = (await createSubResp.Content.ReadFromJsonAsync<ApiResponse<SubscriberDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        // 2. Direct PUT /api/v1/subscribers/{id}/phone using existing SubscriberA1 phone ("771111111") ->
        //    succeeds, shifts "773000111" into PreviousPhone, and returns SharedWithOtherMeters warning!
        var updatePhoneResp = await empAClient.PutAsJsonAsync(
            $"/api/v1/subscribers/{createdSub.Id}/phone",
            new UpdateSubscriberPhoneRequest("0771111111", "مشترك يملك عدادين بنفس الرقم", "OFFICE-TAB-1"));
        updatePhoneResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var phoneResult = (await updatePhoneResp.Content.ReadFromJsonAsync<ApiResponse<UpdateSubscriberPhoneResultDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        phoneResult.Updated.Should().BeTrue();
        phoneResult.CurrentPhone.Should().Be("771111111");
        phoneResult.PreviousPhone.Should().Be("773000111");
        phoneResult.SharedWithOtherMeters.Should().Contain(m => m.SubscriberId == _factory.Seeded.SubscriberA1Id);

        // 3. Verify GET /phone-history & SyncPull previousPhone
        var historyResp = await empAClient.GetAsync($"/api/v1/subscribers/{createdSub.Id}/phone-history");
        historyResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var historyList = (await historyResp.Content.ReadFromJsonAsync<ApiResponse<IReadOnlyList<SubscriberPhoneHistoryDto>>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        historyList.Should().ContainSingle(h => h.OldPhone == "773000111" && h.NewPhone == "771111111");

        var pullAfterPhone = (await (await empAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        pullAfterPhone.Subscribers.Should().Contain(s =>
            s.Id == createdSub.Id &&
            s.Phone == "771111111" &&
            s.PreviousPhone == "773000111" &&
            s.PhoneUpdatedAtUtc != null);

        // 4. Direct POST /api/v1/subscribers/{id}/meter-replacement (BurntOrFaulty)
        var replaceResp = await adminAClient.PostAsJsonAsync(
            $"/api/v1/subscribers/{createdSub.Id}/meter-replacement",
            new ReplaceSubscriberMeterRequest(
                MeterReplacementType.BurntOrFaulty,
                "MA-P3-NEW",
                9940m,
                0m,
                "احتراق العداد القديم بسبب التماس",
                "ADMIN-WEB"));
        replaceResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var replacementsResp = await empAClient.GetAsync($"/api/v1/subscribers/{createdSub.Id}/meter-replacements");
        replacementsResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var replacementsList = (await replacementsResp.Content.ReadFromJsonAsync<ApiResponse<IReadOnlyList<MeterReplacementDto>>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;
        replacementsList.Should().ContainSingle(r => r.OldMeterNumber == "MA-P3-01" && r.NewMeterNumber == "MA-P3-NEW");

        // 5. SyncPush Phase 3 batch:
        //    - Stale phone update (older than step 2) -> safely marked stale without overwriting 771111111
        //    - Two prior normal readings in two cycles (20 kWh, 22 kWh) + a third reading with a SharpSpike (90 kWh)
        long cycle1Id = pullInit.ActiveBillingCycle!.Id;

        var push1 = await empAClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [new SyncReadingItem(Guid.NewGuid(), createdSub.Id, cycle1Id, "DEV-1", 20m, ReadingStatus.Normal, null, null, baseTime.AddMinutes(-3))],
                Payments: [],
                PhoneUpdates: [new SyncPhoneUpdateItem(Guid.NewGuid(), createdSub.Id, "770123456", "تغيير قديم", "DEV-1", baseTime.AddHours(-2))]));
        push1.StatusCode.Should().Be(HttpStatusCode.OK);
        var push1Data = (await push1.Content.ReadFromJsonAsync<ApiResponse<SyncPushResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        push1Data.StalePhoneUpdateUuids.Should().ContainSingle();

        // Close cycle 1, open cycle 2 (read +22 kWh -> 42m), close cycle 2, open cycle 3 (spike +90 kWh -> 132m)
        (await adminAClient.PostAsync($"/api/v1/admin/cycles/{cycle1Id}/close", null))
            .EnsureSuccessStatusCode();
        var openC2 = await adminAClient.PostAsJsonAsync("/api/v1/admin/cycles", new OpenBillingCycleCommand("دورة اختبار 2", 437L));
        openC2.EnsureSuccessStatusCode();

        var push2 = await empAClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [new SyncReadingItem(Guid.NewGuid(), createdSub.Id, null, "DEV-1", 42m, ReadingStatus.Normal, null, null, baseTime.AddMinutes(-2))],
                Payments: []));
        push2.EnsureSuccessStatusCode();

        var pullC2 = (await (await empAClient.GetAsync("/api/v1/sync/pull"))
            .Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        (await adminAClient.PostAsync($"/api/v1/admin/cycles/{pullC2.ActiveBillingCycle!.Id}/close", null))
            .EnsureSuccessStatusCode();
        (await adminAClient.PostAsJsonAsync("/api/v1/admin/cycles", new OpenBillingCycleCommand("دورة اختبار 3", 437L)))
            .EnsureSuccessStatusCode();

        Guid spikeReadingUuid = Guid.NewGuid();
        var push3 = await empAClient.PostAsJsonAsync(
            "/api/v1/sync/push",
            new SyncPushCommand(
                Readings: [new SyncReadingItem(spikeReadingUuid, createdSub.Id, null, "DEV-1", 132m, ReadingStatus.Normal, null, null, baseTime.AddMinutes(-1))],
                Payments: []));
        push3.StatusCode.Should().Be(HttpStatusCode.OK);
        var push3Data = (await push3.Content.ReadFromJsonAsync<ApiResponse<SyncPushResult>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        push3Data.FlaggedAnomalyReadingUuids.Should().Contain(spikeReadingUuid);

        // 6. Verify Admin Dashboard FieldAlerts contains all 3 Phase 3 alert categories for Station A
        var dashAResp = await adminAClient.GetAsync("/api/v1/admin/dashboard");
        dashAResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var dashA = (await dashAResp.Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        dashA.FieldAlerts.Should().NotBeNull();
        dashA.FieldAlerts!.ConsumptionAnomalies.Should().Contain(a =>
            a.SubscriberId == createdSub.Id && a.AnomalyType == ReadingAnomalyType.SharpSpike);
        dashA.FieldAlerts.PhoneChanges.Should().Contain(p =>
            p.SubscriberId == createdSub.Id && p.NewPhone == "771111111");
        dashA.FieldAlerts.MeterReplacements.Should().Contain(m =>
            m.SubscriberId == createdSub.Id && m.NewMeterNumber == "MA-P3-NEW");

        // 7. Strict Multi-Tenancy Isolation: Station B Admin gets 404 on Station A phone-history & meter-replacements,
        //    and Station B Dashboard FieldAlerts NEVER leaks Station A records!
        (await adminBClient.GetAsync($"/api/v1/subscribers/{createdSub.Id}/phone-history"))
            .StatusCode.Should().Be(HttpStatusCode.NotFound);
        (await adminBClient.GetAsync($"/api/v1/subscribers/{createdSub.Id}/meter-replacements"))
            .StatusCode.Should().Be(HttpStatusCode.NotFound);

        var dashB = (await (await adminBClient.GetAsync("/api/v1/admin/dashboard"))
            .Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(TestWebApplicationFactory.JsonOptions))!.Data!;
        dashB.FieldAlerts!.ConsumptionAnomalies.Should().NotContain(a => a.SubscriberId == createdSub.Id);
        dashB.FieldAlerts.PhoneChanges.Should().NotContain(p => p.SubscriberId == createdSub.Id);
        dashB.FieldAlerts.MeterReplacements.Should().NotContain(m => m.SubscriberId == createdSub.Id);
    }
}
