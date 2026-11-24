using System.Globalization;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Utilities;
using PowerStation.Domain.Entities;

namespace PowerStation.Application.Features.Subscribers.Import;

internal sealed record ValidatedImportRow(
    int RowNumber,
    string FullName,
    string NormalizedName,
    string NormalizedPhone,
    string MeterNumber,
    string ZoneName,
    string NormalizedZoneKey,
    long SubscriptionPlanId,
    string PlanName,
    int RouteSequence,
    decimal LastMeterReading,
    long OpeningBalance);

internal sealed record ImportValidationSummary(
    SubscriberImportPreviewDto Preview,
    IReadOnlyList<ValidatedImportRow> ValidRows,
    IReadOnlyDictionary<string, string> MissingZonesByKey);

internal static class SubscriberImportValidator
{
    public static ImportValidationSummary ValidateRows(
        IReadOnlyList<RawSubscriberImportRow> rawRows,
        IReadOnlyList<Subscriber> existingSubscribers,
        IReadOnlyList<Zone> existingZones,
        IReadOnlyList<SubscriptionPlan> plans)
    {
        var existingMeters = new HashSet<string>(
            existingSubscribers.Count,
            StringComparer.OrdinalIgnoreCase);

        var maxSequenceByZoneKey = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
        var zoneByKey = new Dictionary<string, Zone>(existingZones.Count, StringComparer.OrdinalIgnoreCase);

        foreach (var z in existingZones)
        {
            string key = NormalizeLookupKey(z.Name);
            zoneByKey.TryAdd(key, z);
            maxSequenceByZoneKey.TryAdd(key, 0);
        }

        var zoneIdToKey = existingZones.ToDictionary(z => z.Id, z => NormalizeLookupKey(z.Name));
        foreach (var s in existingSubscribers)
        {
            existingMeters.Add(s.MeterNumber);
            if (zoneIdToKey.TryGetValue(s.ZoneId, out string? zKey))
            {
                int currentMax = maxSequenceByZoneKey.GetValueOrDefault(zKey, 0);
                if (s.RouteSequence > currentMax)
                {
                    maxSequenceByZoneKey[zKey] = s.RouteSequence;
                }
            }
        }

        SubscriptionPlan? defaultPlan =
            plans.FirstOrDefault(p => p.IsDefault && p.IsActive) ??
            plans.FirstOrDefault(p => p.IsActive) ??
            plans.FirstOrDefault();

        var planByKey = new Dictionary<string, SubscriptionPlan>(StringComparer.OrdinalIgnoreCase);
        foreach (var p in plans.Where(p => p.IsActive))
        {
            planByKey.TryAdd(NormalizeLookupKey(p.Name), p);
            planByKey.TryAdd(p.Name.Trim(), p);
        }

        var seenMetersInFile = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var missingZonesByKey = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        var previewRows = new List<SubscriberImportRowPreviewDto>(rawRows.Count);
        var rowErrors = new List<SubscriberImportRowErrorDto>();
        var validRows = new List<ValidatedImportRow>(rawRows.Count);

        foreach (var raw in rawRows)
        {
            var errors = new List<string>();

            string fullName = raw.FullName.Trim();
            string normalizedName = YemeniDataNormalizer.NormalizeArabicText(fullName);
            if (string.IsNullOrWhiteSpace(fullName) || string.IsNullOrWhiteSpace(normalizedName))
            {
                errors.Add("اسم المشترك مطلوب.");
            }

            string normalizedPhone = YemeniDataNormalizer.NormalizeYemeniPhone(raw.Phone);
            if (!YemeniDataNormalizer.IsValidYemeniPhone(raw.Phone))
            {
                errors.Add("رقم الهاتف غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).");
            }

            string meterNumber = YemeniDataNormalizer.NormalizeDigits(raw.MeterNumber).Trim();
            if (string.IsNullOrWhiteSpace(meterNumber))
            {
                errors.Add("رقم العداد مطلوب.");
            }
            else if (!seenMetersInFile.Add(meterNumber))
            {
                errors.Add($"رقم العداد ({meterNumber}) مكرر داخل نفس الملف.");
            }
            else if (existingMeters.Contains(meterNumber))
            {
                errors.Add($"رقم العداد ({meterNumber}) مسجل مسبقاً لمشترك في المحطة.");
            }

            string zoneName = raw.ZoneName.Trim();
            string zoneKey = NormalizeLookupKey(zoneName);
            if (string.IsNullOrWhiteSpace(zoneName) || string.IsNullOrWhiteSpace(zoneKey))
            {
                errors.Add("اسم المنطقة / الحارة مطلوب.");
            }

            SubscriptionPlan? resolvedPlan = defaultPlan;
            if (!string.IsNullOrWhiteSpace(raw.PlanName))
            {
                string planLookup = NormalizeLookupKey(raw.PlanName);
                if (!planByKey.TryGetValue(planLookup, out resolvedPlan) &&
                    !planByKey.TryGetValue(raw.PlanName.Trim(), out resolvedPlan))
                {
                    errors.Add($"خطة الاشتراك ({raw.PlanName.Trim()}) غير موجودة في المحطة.");
                }
            }
            else if (resolvedPlan is null)
            {
                errors.Add("لا توجد خطة اشتراك افتراضية مفعلة في المحطة.");
            }

            decimal lastReading = 0m;
            string readingAscii = YemeniDataNormalizer.NormalizeDigits(raw.LastMeterReadingRaw).Trim();
            if (!string.IsNullOrWhiteSpace(readingAscii))
            {
                if (!decimal.TryParse(
                        readingAscii,
                        NumberStyles.Number,
                        CultureInfo.InvariantCulture,
                        out lastReading) ||
                    lastReading < 0m)
                {
                    errors.Add("القراءة السابقة يجب أن تكون رقماً غير سالب.");
                }
            }

            long openingBalance = 0L;
            string balanceAscii = YemeniDataNormalizer.NormalizeDigits(raw.OpeningBalanceRaw)
                .Replace(",", string.Empty, StringComparison.Ordinal)
                .Trim();

            if (!string.IsNullOrWhiteSpace(balanceAscii))
            {
                if (!long.TryParse(
                        balanceAscii,
                        NumberStyles.AllowLeadingSign,
                        CultureInfo.InvariantCulture,
                        out openingBalance))
                {
                    errors.Add("الرصيد الافتتاحي يجب أن يكون عدداً صحيحاً بالريال اليمني بدون كسور.");
                }
            }

            int routeSequence = 0;
            string routeAscii = YemeniDataNormalizer.NormalizeDigits(raw.RouteSequenceRaw).Trim();
            bool hasExplicitRoute = false;
            if (!string.IsNullOrWhiteSpace(routeAscii))
            {
                if (!int.TryParse(routeAscii, NumberStyles.Integer, CultureInfo.InvariantCulture, out routeSequence) ||
                    routeSequence < 0)
                {
                    errors.Add("ترتيب المسار يجب أن يكون رقماً صحيحاً غير سالب.");
                }
                else
                {
                    hasExplicitRoute = true;
                }
            }

            bool isValid = errors.Count == 0;
            if (isValid)
            {
                if (!zoneByKey.ContainsKey(zoneKey) && !missingZonesByKey.ContainsKey(zoneKey))
                {
                    missingZonesByKey[zoneKey] = zoneName;
                }

                if (!hasExplicitRoute)
                {
                    int nextSeq = maxSequenceByZoneKey.GetValueOrDefault(zoneKey, 0) + 1;
                    maxSequenceByZoneKey[zoneKey] = nextSeq;
                    routeSequence = nextSeq;
                }
                else if (routeSequence > maxSequenceByZoneKey.GetValueOrDefault(zoneKey, 0))
                {
                    maxSequenceByZoneKey[zoneKey] = routeSequence;
                }

                validRows.Add(new ValidatedImportRow(
                    raw.RowNumber,
                    fullName,
                    normalizedName,
                    normalizedPhone,
                    meterNumber,
                    zoneByKey.TryGetValue(zoneKey, out var existingZone) ? existingZone.Name : missingZonesByKey[zoneKey],
                    zoneKey,
                    resolvedPlan!.Id,
                    resolvedPlan.Name,
                    routeSequence,
                    Math.Round(lastReading, 2, MidpointRounding.AwayFromZero),
                    openingBalance));
            }
            else
            {
                rowErrors.Add(new SubscriberImportRowErrorDto(raw.RowNumber, meterNumber, errors));
            }

            previewRows.Add(new SubscriberImportRowPreviewDto(
                raw.RowNumber,
                isValid,
                fullName,
                normalizedPhone,
                meterNumber,
                zoneName,
                resolvedPlan?.Name ?? raw.PlanName?.Trim() ?? string.Empty,
                routeSequence,
                lastReading,
                openingBalance,
                errors));
        }

        var preview = new SubscriberImportPreviewDto(
            TotalRows: rawRows.Count,
            ValidCount: validRows.Count,
            InvalidCount: rowErrors.Count,
            NewZonesToCreate: missingZonesByKey.Values.ToList(),
            Rows: previewRows,
            Errors: rowErrors);

        return new ImportValidationSummary(preview, validRows, missingZonesByKey);
    }

    public static string NormalizeLookupKey(string? value) =>
        YemeniDataNormalizer.NormalizeArabicText(value).ToLowerInvariant();
}
