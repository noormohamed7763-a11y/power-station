import 'server_anchored_clock.dart';

final class OfflineGuardrailDecision {
  const OfflineGuardrailDecision({
    required this.canCollectCash,
    required this.canReadMeters,
    required this.isCashCapExceeded,
    required this.isHoursCapExceeded,
    required this.isClockTampered,
    this.blockReasonArabic,
  });

  final bool canCollectCash;

  /// Per AGENTS.md Section 6.5 & 12: Meter reading MUST NEVER be blocked by offline caps.
  final bool canReadMeters;

  final bool isCashCapExceeded;
  final bool isHoursCapExceeded;
  final bool isClockTampered;
  final String? blockReasonArabic;
}

final class OfflineGuardrail {
  const OfflineGuardrail(this._anchoredClock);

  final ServerAnchoredClock _anchoredClock;

  OfflineGuardrailDecision evaluate({
    required int unsyncedCashTotal,
    required int? maxOfflineCashLimit,
    required int? maxOfflineHoursLimit,
    required ClockAnchor? clockAnchor,
    int proposedNewPaymentAmount = 0,
  }) {
    final bool cashExceeded = maxOfflineCashLimit != null &&
        (unsyncedCashTotal >= maxOfflineCashLimit ||
            (proposedNewPaymentAmount > 0 &&
                unsyncedCashTotal + proposedNewPaymentAmount > maxOfflineCashLimit));

    final bool hoursExceeded = maxOfflineHoursLimit != null &&
        clockAnchor != null &&
        _anchoredClock.offlineElapsedHours(clockAnchor) >= maxOfflineHoursLimit;

    final bool clockTampered = clockAnchor != null &&
        _anchoredClock.isBackwardClockTamperingDetected(clockAnchor);

    final String? reason = switch ((clockTampered, cashExceeded, hoursExceeded)) {
      (true, _, _) =>
        'تم اكتشاف تلاعب بوقت الجهاز (إرجاع الساعة للخلف). يرجى تصحيح الوقت والمزامنة قبل طباعة أي سند جديد.',
      (_, true, _) =>
        'تم بلوغ الحد الأقصى للتحصيل بدون إنترنت. يرجى المزامنة الآن لإعادة تفعيل طباعة السندات (قراءة العدادات متاحة).',
      (_, _, true) =>
        'تم تجاوز الحد الأقصى لساعات العمل بدون إنترنت. يرجى المزامنة الآن لإعادة تفعيل طباعة السندات (قراءة العدادات متاحة).',
      _ => null,
    };

    return OfflineGuardrailDecision(
      canCollectCash: !cashExceeded && !hoursExceeded && !clockTampered,
      canReadMeters: true,
      isCashCapExceeded: cashExceeded,
      isHoursCapExceeded: hoursExceeded,
      isClockTampered: clockTampered,
      blockReasonArabic: reason,
    );
  }
}
