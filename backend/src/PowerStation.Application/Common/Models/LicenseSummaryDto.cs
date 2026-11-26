using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Common.Models;

public sealed record LicenseSummaryDto(
    LicenseStatus Status,
    DateTime ExpiresAtUtc,
    int DaysRemaining,
    bool IsPerpetual,
    string? ArabicNotice);

public static class LicenseSummaryBuilder
{
    public const int ExpiryWarningThresholdDays = 7;

    public static LicenseSummaryDto Build(Station station, DateTime utcNow)
    {
        ArgumentNullException.ThrowIfNull(station);

        var status = station.EvaluateLicenseStatus(utcNow);
        int daysRemaining = station.GetDaysRemaining(utcNow);
        bool isPerpetual = station.IsPerpetualLicense;

        string? notice = status switch
        {
            LicenseStatus.Active when !isPerpetual && daysRemaining <= ExpiryWarningThresholdDays =>
                $"تنبيه: سينتهي ترخيص المحطة خلال {daysRemaining} يوم. يرجى التواصل لتجديد الاشتراك لتفادي توقف القراءات الجديدة.",
            LicenseStatus.GracePeriod =>
                $"انتهى ترخيص المحطة — أنت حالياً في فترة السماح (متبقي {daysRemaining} يوم). يرجى تجديد الترخيص قبل توقف العمليات الجديدة.",
            LicenseStatus.Expired =>
                "انتهت صلاحية ترخيص المحطة وفترة السماح. تم إيقاف القراءات والدورات والمشتركين الجدد مؤقتاً، بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد وكشوفات الحسابات متاحة بالكامل.",
            LicenseStatus.Suspended =>
                "تم تعليق ترخيص المحطة مؤقتاً من قبل إدارة المنصة. تم إيقاف العمليات الجديدة بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد وكشوفات الحسابات متاحة بالكامل.",
            _ => null
        };

        return new LicenseSummaryDto(
            status,
            station.LicenseExpiresAt,
            daysRemaining,
            isPerpetual,
            notice);
    }
}

public static class LicenseGuard
{
    public static ApiError? CheckNewOperations(Station? station, DateTime utcNow)
    {
        if (station is null)
        {
            return new ApiError(ApplicationErrorCodes.StationInactive, "المحطة غير موجودة.");
        }

        var status = station.EvaluateLicenseStatus(utcNow);
        return status switch
        {
            LicenseStatus.Suspended => new ApiError(
                ApplicationErrorCodes.StationSuspended,
                "تم تعليق ترخيص المحطة مؤقتاً. لا يمكن تنفيذ عمليات جديدة، بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد متاحة."),
            LicenseStatus.Expired => new ApiError(
                ApplicationErrorCodes.StationLicenseExpired,
                "انتهت صلاحية ترخيص المحطة وفترة السماح. لا يمكن تنفيذ عمليات جديدة، بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد متاحة."),
            _ => null
        };
    }
}
