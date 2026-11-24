using System.Reflection;
using FluentAssertions;
using PowerStation.Domain.Common;

namespace PowerStation.Domain.Tests;

public sealed class ArchitectureTests
{
    private static readonly Assembly DomainAssembly = typeof(Entity).Assembly;

    [Fact]
    public void DomainAssembly_ShouldNotReferenceAnyExternalPackagesOrOtherLayers()
    {
        var referencedAssemblies = DomainAssembly.GetReferencedAssemblies();

        var forbidden = referencedAssemblies
            .Where(a =>
                a.Name is not null &&
                !a.Name.StartsWith("System", StringComparison.Ordinal) &&
                !string.Equals(a.Name, "netstandard", StringComparison.Ordinal) &&
                !string.Equals(a.Name, "mscorlib", StringComparison.Ordinal))
            .Select(a => a.Name)
            .ToList();

        forbidden.Should().BeEmpty(
            "PowerStation.Domain must have ZERO NuGet packages and ZERO references to other layers.");
    }

    [Fact]
    public void AllConcreteDomainEntities_ShouldBeSealed()
    {
        var concreteEntities = DomainAssembly
            .GetTypes()
            .Where(t => t.IsClass && !t.IsAbstract && typeof(Entity).IsAssignableFrom(t))
            .ToList();

        concreteEntities.Should().NotBeEmpty();

        foreach (var entityType in concreteEntities)
        {
            entityType.IsSealed.Should().BeTrue(
                $"Domain entity {entityType.Name} must be sealed.");
        }
    }

    [Fact]
    public void AllDomainEntityProperties_ShouldHaveNonPublicSetters()
    {
        var entityTypes = DomainAssembly
            .GetTypes()
            .Where(t => t.IsClass && typeof(Entity).IsAssignableFrom(t))
            .ToList();

        foreach (var entityType in entityTypes)
        {
            var properties = entityType.GetProperties(
                BindingFlags.Public | BindingFlags.Instance | BindingFlags.DeclaredOnly);

            foreach (var prop in properties)
            {
                if (prop.SetMethod is not null)
                {
                    prop.SetMethod.IsPublic.Should().BeFalse(
                        $"Property {entityType.Name}.{prop.Name} must not expose a public setter.");
                }
            }
        }
    }

    [Fact]
    public void NoDomainEntity_ShouldUseFloatOrDoubleForMoneyOrReadings()
    {
        var entityTypes = DomainAssembly
            .GetTypes()
            .Where(t => t.IsClass && typeof(Entity).IsAssignableFrom(t))
            .ToList();

        foreach (var entityType in entityTypes)
        {
            var properties = entityType.GetProperties(BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance);

            foreach (var prop in properties)
            {
                var underlyingType = Nullable.GetUnderlyingType(prop.PropertyType) ?? prop.PropertyType;
                underlyingType.Should().NotBe(typeof(float),
                    $"Entity {entityType.Name}.{prop.Name} must never use float.");
                underlyingType.Should().NotBe(typeof(double),
                    $"Entity {entityType.Name}.{prop.Name} must never use double.");
            }
        }
    }

    [Fact]
    public void AllDomainEnums_ShouldUseByteUnderlyingType()
    {
        var domainEnums = DomainAssembly
            .GetTypes()
            .Where(t => t.IsEnum)
            .ToList();

        domainEnums.Should().NotBeEmpty();

        foreach (var enumType in domainEnums)
        {
            Enum.GetUnderlyingType(enumType).Should().Be(typeof(byte),
                $"Enum {enumType.Name} must use byte underlying type to match SQL TINYINT.");
        }
    }
}
