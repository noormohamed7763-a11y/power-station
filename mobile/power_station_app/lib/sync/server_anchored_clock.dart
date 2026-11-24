abstract interface class MonotonicClock {
  int get elapsedMilliseconds;
  DateTime get wallClockUtc;
}

final class SystemMonotonicClock implements MonotonicClock {
  SystemMonotonicClock() : _stopwatch = Stopwatch()..start();

  final Stopwatch _stopwatch;

  @override
  int get elapsedMilliseconds => _stopwatch.elapsedMilliseconds;

  @override
  DateTime get wallClockUtc => DateTime.now().toUtc();
}

final class ClockAnchor {
  const ClockAnchor({
    required this.serverTimeUtc,
    required this.monotonicMs,
  });

  final DateTime serverTimeUtc;
  final int monotonicMs;
}

/// Anchors server UTC time to device monotonic uptime so backward wall-clock
/// tampering cannot bypass offline hour caps.
final class ServerAnchoredClock {
  const ServerAnchoredClock(this._clock);

  final MonotonicClock _clock;

  ClockAnchor createAnchor(DateTime serverTimeUtc) => ClockAnchor(
        serverTimeUtc: serverTimeUtc.toUtc(),
        monotonicMs: _clock.elapsedMilliseconds,
      );

  /// Elapsed offline milliseconds strictly from monotonic uptime.
  int offlineElapsedMilliseconds(ClockAnchor anchor) {
    final int delta = _clock.elapsedMilliseconds - anchor.monotonicMs;
    return delta < 0 ? 0 : delta;
  }

  /// Elapsed offline hours strictly from monotonic uptime (immune to wall-clock tampering).
  double offlineElapsedHours(ClockAnchor anchor) =>
      offlineElapsedMilliseconds(anchor) / Duration.millisecondsPerHour;

  DateTime anchoredNowUtc(ClockAnchor anchor) =>
      anchor.serverTimeUtc.add(Duration(milliseconds: offlineElapsedMilliseconds(anchor)));

  /// Detects if the user turned the phone's wall clock backward beyond [tolerance].
  bool isBackwardClockTamperingDetected(
    ClockAnchor anchor, {
    Duration tolerance = const Duration(minutes: 5),
  }) {
    final DateTime expectedUtc = anchoredNowUtc(anchor);
    final DateTime wallUtc = _clock.wallClockUtc;
    return wallUtc.isBefore(expectedUtc.subtract(tolerance));
  }
}
