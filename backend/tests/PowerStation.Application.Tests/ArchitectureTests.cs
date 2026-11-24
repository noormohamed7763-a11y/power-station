using System.Reflection;
using FluentAssertions;
using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Tests;

public sealed class ArchitectureTests
{
    private static readonly Assembly ApplicationAssembly = typeof(Result).Assembly;

    [Fact]
    public void ApplicationAssembly_ShouldNotReferenceInfrastructureApiEfCoreOrAspNetCore()
    {
        var referencedNames = ApplicationAssembly
            .GetReferencedAssemblies()
            .Select(a => a.Name ?? string.Empty)
            .ToList();

        referencedNames.Should().NotContain(n =>
            n.Equals("PowerStation.Infrastructure", StringComparison.OrdinalIgnoreCase) ||
            n.Equals("PowerStation.API", StringComparison.OrdinalIgnoreCase) ||
            n.StartsWith("Microsoft.EntityFrameworkCore", StringComparison.OrdinalIgnoreCase) ||
            n.StartsWith("Microsoft.AspNetCore", StringComparison.OrdinalIgnoreCase) ||
            n.StartsWith("ClosedXML", StringComparison.OrdinalIgnoreCase) ||
            n.StartsWith("DocumentFormat.OpenXml", StringComparison.OrdinalIgnoreCase) ||
            n.StartsWith("EPPlus", StringComparison.OrdinalIgnoreCase));
    }

    [Fact]
    public void AllFeatureHandlers_ShouldBeSealed()
    {
        var handlerTypes = ApplicationAssembly
            .GetTypes()
            .Where(t =>
                t.IsClass &&
                !t.IsAbstract &&
                t.Namespace is not null &&
                t.Namespace.StartsWith("PowerStation.Application.Features", StringComparison.Ordinal) &&
                t.Name.EndsWith("Handler", StringComparison.Ordinal))
            .ToList();

        handlerTypes.Should().NotBeEmpty();

        foreach (var handlerType in handlerTypes)
        {
            handlerType.IsSealed.Should().BeTrue(
                $"Feature handler {handlerType.Name} must be sealed.");
        }
    }
}
