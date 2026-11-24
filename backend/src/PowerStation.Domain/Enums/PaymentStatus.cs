namespace PowerStation.Domain.Enums;

public enum PaymentStatus : byte
{
    Active = 1,
    PendingCancellation = 2,
    Cancelled = 3
}
