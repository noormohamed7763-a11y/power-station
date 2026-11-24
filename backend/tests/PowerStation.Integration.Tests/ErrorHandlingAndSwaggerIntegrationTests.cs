using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using FluentAssertions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using PowerStation.API.Common;
using PowerStation.API.Controllers;
using PowerStation.Infrastructure.Persistence;

namespace PowerStation.Integration.Tests;

public sealed class ErrorHandlingAndSwaggerIntegrationTests : IClassFixture<TestWebApplicationFactory>
{
    private readonly TestWebApplicationFactory _factory;

    public ErrorHandlingAndSwaggerIntegrationTests(TestWebApplicationFactory factory) => _factory = factory;

    private static bool ContainsArabic(string? text) =>
        !string.IsNullOrWhiteSpace(text) && text.Any(c => c is >= '\u0600' and <= '\u06FF');

    [Fact]
    public async Task InvalidJsonPayload_ShouldReturn400InUnifiedEnvelopeWithArabicMessage()
    {
        using var client = _factory.CreateClient();
        using var invalidJson = new StringContent("{ invalid-json", Encoding.UTF8, "application/json");

        var response = await client.PostAsync("/api/v1/auth/login", invalidJson);

        response.StatusCode.Should().Be(HttpStatusCode.BadRequest);
        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);

        envelope!.Success.Should().BeFalse();
        envelope.Error.Should().NotBeNull();
        envelope.Error!.Code.Should().Be("VALIDATION_ERROR");
        ContainsArabic(envelope.Error.Message).Should().BeTrue();
    }

    [Fact]
    public async Task MissingOrInvalidJwt_ShouldReturn401InUnifiedEnvelopeWithArabicMessage()
    {
        using var client = _factory.CreateClient();

        var unauthResponse = await client.GetAsync("/api/v1/sync/pull");
        unauthResponse.StatusCode.Should().Be(HttpStatusCode.Unauthorized);

        var envelope = await unauthResponse.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        envelope!.Success.Should().BeFalse();
        envelope.Error.Should().NotBeNull();
        ContainsArabic(envelope.Error!.Message).Should().BeTrue();

        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", "not.a.valid.jwt");
        var badTokenResponse = await client.GetAsync("/api/v1/sync/pull");
        badTokenResponse.StatusCode.Should().Be(HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task EmployeeAccessingAdminDashboard_ShouldReturn403InUnifiedEnvelopeWithArabicMessage()
    {
        using var empClient = _factory.CreateClient();
        await TestWebApplicationFactory.LoginAsync(empClient, "777100002", "EmpA@123");

        var response = await empClient.GetAsync("/api/v1/admin/dashboard");
        response.StatusCode.Should().Be(HttpStatusCode.Forbidden);

        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        envelope!.Success.Should().BeFalse();
        envelope.Error.Should().NotBeNull();
        ContainsArabic(envelope.Error!.Message).Should().BeTrue();
    }

    [Fact]
    public async Task UnknownEndpoint_ShouldReturn404InUnifiedEnvelopeWithArabicMessage()
    {
        using var client = _factory.CreateClient();

        var response = await client.GetAsync("/api/v1/does-not-exist");
        response.StatusCode.Should().Be(HttpStatusCode.NotFound);

        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<object?>>(
            TestWebApplicationFactory.JsonOptions);
        envelope!.Success.Should().BeFalse();
        envelope.Error.Should().NotBeNull();
        envelope.Error!.Code.Should().Be("NOT_FOUND");
        ContainsArabic(envelope.Error.Message).Should().BeTrue();
    }

    [Fact]
    public async Task HealthEndpoint_ShouldReturn200HealthyInUnifiedEnvelope()
    {
        using var client = _factory.CreateClient();

        var response = await client.GetAsync("/api/v1/health");
        response.StatusCode.Should().Be(HttpStatusCode.OK);

        var envelope = await response.Content.ReadFromJsonAsync<ApiResponse<HealthStatusDto>>(
            TestWebApplicationFactory.JsonOptions);
        envelope!.Success.Should().BeTrue();
        envelope.Data!.Status.Should().Be("Healthy");
        envelope.Data!.Database.Should().Be("Connected");
    }

    [Fact]
    public async Task SwaggerEndpoints_InDevelopmentEnvironment_ShouldReturn200()
    {
        string devDbName = $"PowerStation_DevSwagger_{Guid.NewGuid():N}";
        string connString =
            $"Server=(localdb)\\MSSQLLocalDB;Database={devDbName};Trusted_Connection=True;TrustServerCertificate=True;Pooling=False;";

        await using var devFactory = new WebApplicationFactory<Program>()
            .WithWebHostBuilder(builder =>
            {
                builder.UseEnvironment("Development");
                builder.UseSetting("ConnectionStrings:DefaultConnection", connString);
                builder.ConfigureServices(services =>
                {
                    var descriptor = services.SingleOrDefault(
                        d => d.ServiceType == typeof(DbContextOptions<AppDbContext>));
                    if (descriptor is not null)
                    {
                        services.Remove(descriptor);
                    }

                    services.AddDbContext<AppDbContext>(options => options.UseSqlServer(connString));
                });
            });

        try
        {
            using var client = devFactory.CreateClient();

            var swaggerJson = await client.GetAsync("/swagger/v1/swagger.json");
            swaggerJson.StatusCode.Should().Be(HttpStatusCode.OK);
            string jsonBody = await swaggerJson.Content.ReadAsStringAsync();
            jsonBody.Should().Contain("PowerStation API");
            jsonBody.Should().Contain("Bearer");

            var swaggerUi = await client.GetAsync("/swagger/index.html");
            swaggerUi.StatusCode.Should().Be(HttpStatusCode.OK);
        }
        finally
        {
            using var scope = devFactory.Services.CreateScope();
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            await db.Database.EnsureDeletedAsync();
        }
    }
}
