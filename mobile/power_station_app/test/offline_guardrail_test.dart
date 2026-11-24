import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/sync/offline_guardrail.dart';
import 'package:power_station_app/sync/server_anchored_clock.dart';

final class FakeMonotonicClock implements MonotonicClock {
  FakeMonotonicClock({
    required this.elapsedMilliseconds,
    required this.wallClockUtc,
  });

  @override
  int elapsedMilliseconds;

  @override
  DateTime wallClockUtc;
}

void main() {
  group('OfflineGuardrail & ServerAnchoredClock', () {
    test('cash cap exceeded blocks collection while keeping meter reading open', () {
      final clock = FakeMonotonicClock(
        elapsedMilliseconds: 1000,
        wallClockUtc: DateTime.utc(2026, 11, 24, 10, 0),
      );
      final guardrail = OfflineGuardrail(ServerAnchoredClock(clock));

      final decision = guardrail.evaluate(
        unsyncedCashTotal: 200000,
        maxOfflineCashLimit: 200000,
        maxOfflineHoursLimit: null,
        clockAnchor: null,
      );

      expect(decision.canCollectCash, isFalse);
      expect(decision.canReadMeters, isTrue);
      expect(decision.isCashCapExceeded, isTrue);
      expect(decision.blockReasonArabic, isNotNull);
    });

    test('hours cap exceeded via monotonic clock blocks collection while keeping meter reading open', () {
      final DateTime syncTime = DateTime.utc(2026, 11, 24, 8, 0);
      final clock = FakeMonotonicClock(
        elapsedMilliseconds: 1000,
        wallClockUtc: syncTime,
      );
      final anchoredClock = ServerAnchoredClock(clock);
      final anchor = anchoredClock.createAnchor(syncTime);

      // Advance monotonic uptime by 12 hours (even if wall clock is also advanced)
      clock.elapsedMilliseconds += 12 * Duration.millisecondsPerHour;
      clock.wallClockUtc = syncTime.add(const Duration(hours: 12));

      final guardrail = OfflineGuardrail(anchoredClock);
      final decision = guardrail.evaluate(
        unsyncedCashTotal: 5000,
        maxOfflineCashLimit: 500000,
        maxOfflineHoursLimit: 12,
        clockAnchor: anchor,
      );

      expect(decision.canCollectCash, isFalse);
      expect(decision.canReadMeters, isTrue);
      expect(decision.isHoursCapExceeded, isTrue);
    });

    test('backward wall-clock tampering is detected and blocks collection', () {
      final DateTime syncTime = DateTime.utc(2026, 11, 24, 12, 0);
      final clock = FakeMonotonicClock(
        elapsedMilliseconds: 5000,
        wallClockUtc: syncTime,
      );
      final anchoredClock = ServerAnchoredClock(clock);
      final anchor = anchoredClock.createAnchor(syncTime);

      // User turns phone clock backward by 2 hours while 10 minutes of monotonic time elapsed
      clock.elapsedMilliseconds += 10 * Duration.millisecondsPerMinute;
      clock.wallClockUtc = syncTime.subtract(const Duration(hours: 2));

      final guardrail = OfflineGuardrail(anchoredClock);
      final decision = guardrail.evaluate(
        unsyncedCashTotal: 0,
        maxOfflineCashLimit: null,
        maxOfflineHoursLimit: 24,
        clockAnchor: anchor,
      );

      expect(decision.canCollectCash, isFalse);
      expect(decision.canReadMeters, isTrue);
      expect(decision.isClockTampered, isTrue);
      expect(decision.blockReasonArabic, contains('تلاعب'));
    });

    test('disabled optional caps (null) allow unrestricted collection', () {
      final clock = FakeMonotonicClock(
        elapsedMilliseconds: 1000,
        wallClockUtc: DateTime.utc(2026, 11, 24, 10, 0),
      );
      final guardrail = OfflineGuardrail(ServerAnchoredClock(clock));

      final decision = guardrail.evaluate(
        unsyncedCashTotal: 5000000,
        maxOfflineCashLimit: null,
        maxOfflineHoursLimit: null,
        clockAnchor: null,
      );

      expect(decision.canCollectCash, isTrue);
      expect(decision.canReadMeters, isTrue);
      expect(decision.blockReasonArabic, isNull);
    });
  });
}
