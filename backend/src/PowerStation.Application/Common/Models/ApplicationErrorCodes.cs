namespace PowerStation.Application.Common.Models;

public static class ApplicationErrorCodes
{
    public const string InvalidCredentials = "INVALID_CREDENTIALS";
    public const string InvalidRefreshToken = "INVALID_REFRESH_TOKEN";
    public const string UserInactive = "USER_INACTIVE";
    public const string StationInactive = "STATION_INACTIVE";
    public const string StationSuspended = "STATION_SUSPENDED";
    public const string StationLicenseExpired = "STATION_LICENSE_EXPIRED";
    public const string PlatformAdminInactive = "PLATFORM_ADMIN_INACTIVE";
    public const string Forbidden = "FORBIDDEN";
    public const string NotFound = "NOT_FOUND";
    public const string ValidationFailed = "VALIDATION_FAILED";
    public const string DuplicateEntry = "DUPLICATE_ENTRY";
    public const string NoActiveBillingCycle = "NO_ACTIVE_BILLING_CYCLE";
    public const string NoUnsettledPayments = "NO_UNSETTLED_PAYMENTS";
    public const string SyncFailed = "SYNC_FAILED";
}
