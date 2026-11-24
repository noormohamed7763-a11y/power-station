namespace PowerStation.Domain.Enums;

public enum LedgerEntryType : byte
{
    OpeningBalance = 1,
    WeeklyInvoiceDebit = 2,
    PaymentCredit = 3,
    PaymentReversalDebit = 4,
    ExtraFeeDebit = 5,
    ReadingAdjustment = 6
}
