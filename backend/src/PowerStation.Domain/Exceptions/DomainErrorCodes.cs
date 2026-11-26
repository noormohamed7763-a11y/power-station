namespace PowerStation.Domain.Exceptions;

public static class DomainErrorCodes
{
    public const string InvalidInput = "INVALID_INPUT";
    public const string NegativeAmountNotAllowed = "NEGATIVE_AMOUNT_NOT_ALLOWED";
    public const string ZeroOrNegativeAmountNotAllowed = "ZERO_OR_NEGATIVE_AMOUNT_NOT_ALLOWED";
    public const string InvalidLedgerEntrySign = "INVALID_LEDGER_ENTRY_SIGN";
    public const string BalanceOverflow = "BALANCE_OVERFLOW";
    public const string ReadingLowerThanPrevious = "READING_LOWER_THAN_PREVIOUS";
    public const string BillingCycleAlreadyClosed = "BILLING_CYCLE_ALREADY_CLOSED";
    public const string PaymentAlreadySettled = "PAYMENT_ALREADY_SETTLED";
    public const string PaymentNotActive = "PAYMENT_NOT_ACTIVE";
    public const string PaymentNotPendingCancellation = "PAYMENT_NOT_PENDING_CANCELLATION";
    public const string CancellationReasonRequired = "CANCELLATION_REASON_REQUIRED";
    public const string AdminApprovalRequired = "ADMIN_APPROVAL_REQUIRED";
    public const string InvalidOfflineCapConfiguration = "INVALID_OFFLINE_CAP_CONFIGURATION";
    public const string InvalidPlanConfiguration = "INVALID_PLAN_CONFIGURATION";
    public const string InvalidSettlement = "INVALID_SETTLEMENT";
    public const string PhoneChangeReasonRequired = "PHONE_CHANGE_REASON_REQUIRED";
    public const string MeterReplacementReasonRequired = "METER_REPLACEMENT_REASON_REQUIRED";
    public const string InvalidMeterReplacement = "INVALID_METER_REPLACEMENT";
    public const string InvalidAnomalyFlag = "INVALID_ANOMALY_FLAG";
    public const string SmsInvalidStateTransition = "SMS_INVALID_STATE_TRANSITION";
    public const string SmsMessageTooLong = "SMS_MESSAGE_TOO_LONG";
    public const string InvalidLicenseExpiry = "INVALID_LICENSE_EXPIRY";
    public const string StationSuspended = "STATION_SUSPENDED";
    public const string StationLicenseExpired = "STATION_LICENSE_EXPIRED";
    public const string PlatformAdminInactive = "PLATFORM_ADMIN_INACTIVE";
}
