using PowerStation.Infrastructure.Security;

namespace PowerStation.API.Security;

public static class ProductionSecurityValidator
{
    private static readonly string[] ForbiddenKeyFragments = ["dev", "changeme", "placeholder"];
    private static readonly string[] ForbiddenConnectionFragments = ["localdb", "(localdb)"];

    public static void Validate(IConfiguration configuration, string environmentName)
    {
        ArgumentNullException.ThrowIfNull(configuration);

        if (string.Equals(environmentName, "Development", StringComparison.OrdinalIgnoreCase) ||
            string.Equals(environmentName, "Testing", StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        string? signingKey = configuration[$"{JwtOptions.SectionName}:{nameof(JwtOptions.SigningKey)}"];
        if (string.IsNullOrWhiteSpace(signingKey) || signingKey.Trim().Length < 32)
        {
            throw new InvalidOperationException(
                "Production startup blocked: Jwt:SigningKey must be configured and at least 32 characters long.");
        }

        foreach (string fragment in ForbiddenKeyFragments)
        {
            if (signingKey.Contains(fragment, StringComparison.OrdinalIgnoreCase))
            {
                throw new InvalidOperationException(
                    $"Production startup blocked: Jwt:SigningKey contains forbidden development placeholder '{fragment}'.");
            }
        }

        string? connectionString = configuration.GetConnectionString("DefaultConnection");
        if (string.IsNullOrWhiteSpace(connectionString))
        {
            throw new InvalidOperationException(
                "Production startup blocked: ConnectionStrings:DefaultConnection must be configured.");
        }

        foreach (string fragment in ForbiddenConnectionFragments)
        {
            if (connectionString.Contains(fragment, StringComparison.OrdinalIgnoreCase))
            {
                throw new InvalidOperationException(
                    "Production startup blocked: ConnectionStrings:DefaultConnection must not target LocalDB in Production.");
            }
        }
    }
}
