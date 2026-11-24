namespace PowerStation.Domain.Enums;

public enum SmsStatus : byte
{
    Pending = 0,
    Claimed = 1,
    Sent = 2,
    Failed = 3
}
