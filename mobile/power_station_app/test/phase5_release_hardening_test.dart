import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/sync/offline_guardrail.dart';
import 'package:power_station_app/sync/server_anchored_clock.dart';

final class _FakeMonotonicClock implements MonotonicClock {
  _FakeMonotonicClock({
    required this.elapsedMilliseconds,
    required this.wallClockUtc,
  });

  @override
  int elapsedMilliseconds;

  @override
  DateTime wallClockUtc;
}

void main() {
  group('Phase 5 Release Hardening — Offline Clock & Guardrail Integrity', () {
    test('ServerAnchoredClock detects backward wall-clock tampering while keeping meter readings open', () {
      final _FakeMonotonicClock fakeClock = _FakeMonotonicClock(
        elapsedMilliseconds: 0,
        wallClockUtc: DateTime.utc(2026, 11, 26, 12, 0),
      );

      final ServerAnchoredClock anchoredClock = ServerAnchoredClock(fakeClock);
      final ClockAnchor anchor = anchoredClock.createAnchor(DateTime.utc(2026, 11, 26, 12, 0));
      final OfflineGuardrail guardrail = OfflineGuardrail(anchoredClock);

      // Advance monotonic uptime by 6 hours while wall-clock is rolled backward by 3 hours
      fakeClock.elapsedMilliseconds = const Duration(hours: 6).inMilliseconds;
      fakeClock.wallClockUtc = DateTime.utc(2026, 11, 26, 9, 0);

      expect(anchoredClock.offlineElapsedHours(anchor), closeTo(6.0, 0.01));
      expect(anchoredClock.isBackwardClockTamperingDetected(anchor), isTrue);

      final OfflineGuardrailDecision decision = guardrail.evaluate(
        unsyncedCashTotal: 50000,
        maxOfflineCashLimit: 200000,
        maxOfflineHoursLimit: 12,
        clockAnchor: anchor,
      );

      expect(decision.canCollectCash, isFalse);
      expect(decision.isClockTampered, isTrue);
      expect(decision.canReadMeters, isTrue);
    });

    test('OfflineGuardrail allows collection when optional caps are null (disabled)', () {
      final _FakeMonotonicClock fakeClock = _FakeMonotonicClock(
        elapsedMilliseconds: const Duration(hours: 96).inMilliseconds,
        wallClockUtc: DateTime.utc(2026, 11, 30, 12, 0),
      );

      final ServerAnchoredClock anchoredClock = ServerAnchoredClock(fakeClock);
      final ClockAnchor anchor = ClockAnchor(
        serverTimeUtc: DateTime.utc(2026, 11, 26, 12, 0),
        monotonicMs: 0,
      );
      final OfflineGuardrail guardrail = OfflineGuardrail(anchoredClock);

      final OfflineGuardrailDecision decision = guardrail.evaluate(
        unsyncedCashTotal: 5000000,
        maxOfflineCashLimit: null,
        maxOfflineHoursLimit: null,
        clockAnchor: anchor,
      );

      expect(decision.canCollectCash, isTrue);
      expect(decision.canReadMeters, isTrue);
      expect(decision.blockReasonArabic, isNull);
    });
  });
}
