using System.Globalization;
using PowerStation.Domain.Entities;

namespace PowerStation.Application.Features.Sms;

public sealed class SmsTemplateBuilder
{
    public string BuildWeeklyInvoice(
        string stationName,
        string cycleName,
        decimal consumptionKwh,
        long invoiceAmountYer,
        long totalBalanceDueYer)
    {
        string consumptionText = consumptionKwh.ToString("0.##", CultureInfo.InvariantCulture);
        string invoiceText = FormatExactYer(invoiceAmountYer);
        string balanceText = totalBalanceDueYer >= 0
            ? $"إجمالي المستحق: {FormatExactYer(totalBalanceDueYer)}"
            : $"رصيد دائن لك: {FormatExactYer(Math.Abs(totalBalanceDueYer))}";

        return ClampLength(
            $"{stationName.Trim()}: فاتورة {cycleName.Trim()} | الاستهلاك: {consumptionText} ك.و | الفاتورة: {invoiceText} | {balanceText}.");
    }

    public string BuildPaymentReceipt(
        string stationName,
        long amountPaidYer,
        string receiptCode,
        long remainingBalanceYer)
    {
        string paidText = FormatExactYer(amountPaidYer);
        string remainingClause = remainingBalanceYer switch
        {
            > 0L => $"المتبقي عليك: {FormatExactYer(remainingBalanceYer)}",
            0L => "الرصيد مسدد بالكامل",
            _ => $"رصيد دائن لك: {FormatExactYer(Math.Abs(remainingBalanceYer))}"
        };

        return ClampLength(
            $"{stationName.Trim()}: تم استلام {paidText} بموجب سند ({receiptCode.Trim()}). {remainingClause}.");
    }

    public string BuildDisconnectionWarning(
        string stationName,
        string meterNumber,
        long overdueBalanceYer,
        int overdueWeeks)
    {
        string debtText = FormatExactYer(overdueBalanceYer);
        string weeksClause = overdueWeeks > 0 ? $" ({overdueWeeks} أسابيع تأخير)" : string.Empty;

        return ClampLength(
            $"{stationName.Trim()}: إشعار قبل الفصل للعداد ({meterNumber.Trim()}) — المديونية المستحقة: {debtText}{weeksClause}. يرجى السداد لتجنب فصل الخدمة.");
    }

    public string BuildNewPhoneConfirmation(
        string stationName,
        string meterNumber,
        string newPhone) =>
        ClampLength(
            $"{stationName.Trim()}: تم تحديث رقم الهاتف المرتبط بعداد رقم ({meterNumber.Trim()}) إلى ({newPhone.Trim()}) بنجاح.");

    public string BuildOldPhoneSecurityAlert(
        string stationName,
        string meterNumber,
        string newPhone) =>
        ClampLength(
            $"{stationName.Trim()}: تم تحديث رقم الهاتف المرتبط بعداد رقم ({meterNumber.Trim()}) إلى ({newPhone.Trim()}). إذا لم تطلب ذلك يرجى مراجعة إدارة المحطة.");

    private static string FormatExactYer(long amount) =>
        $"{amount.ToString("N0", CultureInfo.InvariantCulture)} ريال";

    private static string ClampLength(string text) =>
        text.Length <= SmsOutboxMessage.MaxMessageBodyLength
            ? text
            : text[..(SmsOutboxMessage.MaxMessageBodyLength - 1)] + "…";
}
