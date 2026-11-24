using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using FluentAssertions;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.Application.Features.Auth;

namespace PowerStation.Integration.Tests;

public sealed class AuthIntegrationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public AuthIntegrationTests(TestWebApplicationFactory factory) => _factory = factory;

    [Fact]
    public async Task Login_RefreshRotation_AndAdminKillSwitch_ShouldWorkEndToEnd()
    {
        using var adminClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(adminClient, "777100001", "AdminA@123");

        // Create a dedicated employee for kill-switch test so other tests are unaffected
        var createResp = await adminClient.PostAsJsonAsync(
            "/api/v1/admin/users",
            new PowerStation.Application.Features.Admin.CreateEmployeeCommand("موظف اختبار", "777100099", "Pass@1234"));
        createResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var createdEmp = (await createResp.Content.ReadFromJsonAsync<ApiResponse<PowerStation.Application.Features.Admin.EmployeeDto>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        // 1. Login with Yemeni phone variant (+967) and verify Unified Envelope
        using var empClient = _factory.CreateClient();
        var loginResp = await empClient.PostAsJsonAsync(
            "/api/v1/auth/login",
            new LoginCommand("+967 777-100-099", "Pass@1234"));
        loginResp.StatusCode.Should().Be(HttpStatusCode.OK);

        var loginEnvelope = await loginResp.Content.ReadFromJsonAsync<ApiResponse<AuthResponse>>(
            TestWebApplicationFactory.JsonOptions);
        loginEnvelope!.Success.Should().BeTrue();
        loginEnvelope.Error.Should().BeNull();
        loginEnvelope.ServerTimeUtc.Should().BeCloseTo(DateTime.UtcNow, TimeSpan.FromMinutes(2));
        loginEnvelope.Data!.AccessToken.Should().NotBeNullOrWhiteSpace();
        loginEnvelope.Data!.RefreshToken.Should().NotBeNullOrWhiteSpace();

        string originalRefresh = loginEnvelope.Data.RefreshToken;

        // 2. Refresh token rotation succeeds once, then replaying the old refresh token fails (401)
        var rotateResp = await empClient.PostAsJsonAsync(
            "/api/v1/auth/refresh",
            new RefreshTokenCommand(originalRefresh));
        rotateResp.StatusCode.Should().Be(HttpStatusCode.OK);
        var rotatedData = (await rotateResp.Content.ReadFromJsonAsync<ApiResponse<AuthResponse>>(
            TestWebApplicationFactory.JsonOptions))!.Data!;

        var replayResp = await empClient.PostAsJsonAsync(
            "/api/v1/auth/refresh",
            new RefreshTokenCommand(originalRefresh));
        replayResp.StatusCode.Should().Be(HttpStatusCode.Unauthorized);

        // 3. Admin triggers instant kill switch (IsActive = false)
        var deactivateResp = await adminClient.PatchAsJsonAsync(
            $"/api/v1/admin/users/{createdEmp.Id}/status",
            new ToggleStatusRequest(false));
        deactivateResp.StatusCode.Should().Be(HttpStatusCode.OK);

        // 4. Both refresh AND existing AccessToken on protected route are immediately rejected (401)
        var refreshAfterKill = await empClient.PostAsJsonAsync(
            "/api/v1/auth/refresh",
            new RefreshTokenCommand(rotatedData.RefreshToken));
        refreshAfterKill.StatusCode.Should().Be(HttpStatusCode.Unauthorized);

        empClient.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", rotatedData.AccessToken);
        var protectedResp = await empClient.GetAsync("/api/v1/sync/pull");
        protectedResp.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
    }
}
