using System.Net;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.Application.Features.Admin;

namespace PowerStation.Integration.Tests;

public sealed class RoleAuthorizationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public RoleAuthorizationTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task Employee_CallingAdminEndpoints_ShouldReceive403ForbiddenInUnifiedEnvelope()
    {
        using var empClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(empClient, "777100002", "EmpA@123");

        var dashResp = await empClient.GetAsync("/api/v1/admin/dashboard");
        dashResp.StatusCode.Should().Be(HttpStatusCode.Forbidden);

        var envelope = await dashResp.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        envelope!.Success.Should().BeFalse();
        envelope.Error.Should().NotBeNull();

        var createUserResp = await empClient.PostAsJsonAsync(
            "/api/v1/admin/users",
            new CreateEmployeeCommand("غير مصرح", "777199999", "Pass@123"));
        createUserResp.StatusCode.Should().Be(HttpStatusCode.Forbidden);

        var extraFeeResp = await empClient.PostAsJsonAsync(
            $"/api/v1/subscribers/{_factory.Seeded.SubscriberA1Id}/extra-fee",
            new AddExtraFeeRequest(2_000L, "رسوم إعادة توصيل"));
        extraFeeResp.StatusCode.Should().Be(HttpStatusCode.Forbidden);
    }
}
