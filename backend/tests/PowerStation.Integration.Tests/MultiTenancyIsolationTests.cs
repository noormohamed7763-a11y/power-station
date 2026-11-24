using System.Net;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.Application.Features.Admin;
using PowerStation.Application.Features.Sync;

namespace PowerStation.Integration.Tests;

public sealed class MultiTenancyIsolationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public MultiTenancyIsolationTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task AuthenticatedStationA_CannotReadStationBSubscribersLedgerOrDashboardData()
    {
        using var clientA = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(clientA, "777100001", "AdminA@123");

        // 1. Sync Pull must return ONLY Station A subscribers (never Station B)
        var pullResp = await clientA.GetAsync("/api/v1/sync/pull");
        pullResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var pullData = (await pullResp.Content.ReadFromJsonAsync<ApiResponse<SyncPullResult>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        pullData.Station.StationId.Should().Be(_factory.Seeded.StationAId);
        pullData.Subscribers.Should().NotContain(s => s.Id == _factory.Seeded.SubscriberB1Id);
        pullData.Subscribers.Should().Contain(s => s.Id == _factory.Seeded.SubscriberA1Id);

        // 2. Direct ledger request for Station B subscriber must return 404 (filtered out by Global Query Filter)
        var ledgerResp = await clientA.GetAsync($"/api/v1/subscribers/{_factory.Seeded.SubscriberB1Id}/ledger");
        ledgerResp.StatusCode.Should().Be(HttpStatusCode.NotFound);

        // 3. Admin dashboard must contain ONLY Station A data
        var dashResp = await clientA.GetAsync("/api/v1/admin/dashboard");
        dashResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var dashboard = (await dashResp.Content.ReadFromJsonAsync<ApiResponse<AdminDashboardDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        dashboard.DisconnectionList.Should().NotContain(d => d.SubscriberId == _factory.Seeded.SubscriberB1Id);
    }
}
