using PowerStation.Domain.Common;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Entities;

public sealed class User : TenantEntity
{
    public string FullName { get; private set; } = string.Empty;
    public string Phone { get; private set; } = string.Empty;
    public string PasswordHash { get; private set; } = string.Empty;
    public UserRole Role { get; private set; }
    public DateTime? LastSyncAt { get; private set; }
    public bool IsActive { get; private set; }
    public DateTime CreatedAt { get; private set; }

    private User()
    {
    }

    public static User Create(
        long stationId,
        string fullName,
        string phone,
        string passwordHash,
        UserRole role,
        DateTime createdAtUtc)
    {
        if (stationId <= 0)
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "معرف المحطة غير صالح.");
        }

        if (string.IsNullOrWhiteSpace(fullName))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "اسم المستخدم مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(phone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "رقم هاتف المستخدم مطلوب.");
        }

        if (string.IsNullOrWhiteSpace(passwordHash))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "كلمة المرور المشفرة مطلوبة.");
        }

        if (!Enum.IsDefined(role))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "صلاحية المستخدم غير صالحة.");
        }

        return new User
        {
            StationId = stationId,
            FullName = fullName.Trim(),
            Phone = phone.Trim(),
            PasswordHash = passwordHash,
            Role = role,
            IsActive = true,
            CreatedAt = createdAtUtc
        };
    }

    public void UpdateProfile(string fullName, string phone)
    {
        if (string.IsNullOrWhiteSpace(fullName) || string.IsNullOrWhiteSpace(phone))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "الاسم ورقم الهاتف مطلوبان.");
        }

        FullName = fullName.Trim();
        Phone = phone.Trim();
    }

    public void UpdatePasswordHash(string newPasswordHash)
    {
        if (string.IsNullOrWhiteSpace(newPasswordHash))
        {
            throw new DomainException(DomainErrorCodes.InvalidInput, "كلمة المرور المشفرة مطلوبة.");
        }

        PasswordHash = newPasswordHash;
    }

    public void Deactivate() => IsActive = false;

    public void Activate() => IsActive = true;

    public void RecordSync(DateTime syncedAtUtc)
    {
        LastSyncAt = syncedAtUtc;
    }
}
