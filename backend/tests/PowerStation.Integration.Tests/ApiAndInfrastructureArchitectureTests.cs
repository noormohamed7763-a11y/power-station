using System.Reflection;
using FluentAssertions;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Controllers;
using PowerStation.Infrastructure.Persistence;

namespace PowerStation.Integration.Tests;

public sealed class ApiAndInfrastructureArchitectureTests
{
    [Fact]
    public void InfrastructureAssembly_ShouldNotReferenceApiAssembly()
    {
        var infraAssembly = typeof(AppDbContext).Assembly;
        var references = infraAssembly.GetReferencedAssemblies().Select(a => a.Name).ToList();

        references.Should().NotContain("PowerStation.API");
    }

    [Fact]
    public void AllApiControllers_ShouldNotInjectAppDbContextDirectly()
    {
        var apiAssembly = typeof(AuthController).Assembly;
        var controllers = apiAssembly
            .GetTypes()
            .Where(t => t.IsClass && !t.IsAbstract && typeof(ControllerBase).IsAssignableFrom(t))
            .ToList();

        controllers.Should().NotBeEmpty();

        foreach (var controller in controllers)
        {
            var ctorParams = controller
                .GetConstructors(BindingFlags.Public | BindingFlags.Instance)
                .SelectMany(c => c.GetParameters())
                .Select(p => p.ParameterType);

            ctorParams.Should().NotContain(typeof(AppDbContext),
                $"Controller {controller.Name} must delegate to Application handlers instead of injecting AppDbContext.");
        }
    }

    [Fact]
    public void ProgramCs_ShouldRemainConciseUnderSixtyNonEmptyLines()
    {
        string programPath = Path.GetFullPath(Path.Combine(
            AppContext.BaseDirectory,
            "..", "..", "..", "..", "..",
            "src", "PowerStation.API", "Program.cs"));

        File.Exists(programPath).Should().BeTrue($"Expected Program.cs at {programPath}");

        int nonEmptyLines = File.ReadAllLines(programPath)
            .Count(line => !string.IsNullOrWhiteSpace(line));

        nonEmptyLines.Should().BeLessThan(60,
            "AGENTS.md mandates keeping Program.cs concise (< 60 lines) via modular DI extensions.");
    }
}
