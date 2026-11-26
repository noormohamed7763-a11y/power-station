using PowerStation.Domain.Common;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

/// <summary>
/// Platform-level SuperAdmin account (NOT a TenantEntity so station Global Query Filters remain strict).
/// </summary>
public sealed class PlatformAdministrator : Entity
{
    public string FullName { get; private set; } = string.Empty;
    public string Username { get; private set; } = string.Empty;
    public string PasswordHash { get; private set; } = string.Empty;
    public bool IsActive { get; private set; }
    public DateTime CreatedAtUtc { get; private set; }
    public DateTime? LastLoginAtUtc { get; private set; }

    private PlatformAdministrator()
    {
    }

    public static PlatformAdministrator Create(
        string fullName,
        string username,
        string passwordHash,
        DateTime createdAtUtc)
    {
        if (string.IsNullOrWhiteSpace(fullName))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم مدير المنصة مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(username) || username.Trim().Length < 3)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المستخدم لمدير المنصة يجب أن يكون 3 أحرف على الأقل.");
        }

        if (string.IsNullOrWhiteSpace(passwordHash))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "كلمة المرور المشفرة مطلوبة.");
        }

        return new PlatformAdministrator
        {
            FullName = fullName.Trim(),
            Username = username.Trim().ToLowerInvariant(),
            PasswordHash = passwordHash,
            IsActive = true,
            CreatedAtUtc = createdAtUtc
        };
    }

    public void RecordLogin(DateTime utcNow) => LastLoginAtUtc = utcNow;

    public void Deactivate() => IsActive = false;

    public void Activate() => IsActive = true;
}
