namespace PowerStation.Domain.Enums;

public enum SmsMessageType : byte
{
    WeeklyInvoice = 1,
    PaymentReceipt = 2,
    DisconnectionWarning = 3,
    PhoneChangeAlert = 4
}
