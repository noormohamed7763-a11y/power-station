namespace PowerStation.Domain.Enums;

public enum LicenseStatus : byte
{
    Active = 1,
    GracePeriod = 2,
    Expired = 3,
    Suspended = 4
}
