sealed class SyncOutcome {
  const SyncOutcome();
}

final class SyncSkippedIdle extends SyncOutcome {
  const SyncSkippedIdle();
}

final class SyncSucceeded extends SyncOutcome {
  const SyncSucceeded({
    required this.pushedReadingsCount,
    required this.pushedPaymentsCount,
    required this.pulledSubscribersCount,
    required this.serverTimeUtc,
    this.pushedPhoneUpdatesCount = 0,
    this.pushedMeterReplacementsCount = 0,
    this.stalePhoneUpdatesCount = 0,
  });

  final int pushedReadingsCount;
  final int pushedPaymentsCount;
  final int pushedPhoneUpdatesCount;
  final int pushedMeterReplacementsCount;
  final int stalePhoneUpdatesCount;
  final int pulledSubscribersCount;
  final DateTime serverTimeUtc;
}

final class SyncFailedRetryScheduled extends SyncOutcome {
  const SyncFailedRetryScheduled({
    required this.failureCount,
    required this.nextRetryDelay,
    required this.errorCode,
    required this.errorMessage,
  });

  final int failureCount;
  final Duration nextRetryDelay;
  final String errorCode;
  final String errorMessage;
}

final class SyncBackoffSchedule {
  const SyncBackoffSchedule._();

  static const List<Duration> delays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(seconds: 120),
  ];

  static Duration delayForAttempt(int consecutiveFailures) {
    if (consecutiveFailures <= 1) {
      return delays.first;
    }
    final int index = consecutiveFailures - 1;
    return index >= delays.length ? delays.last : delays[index];
  }
}
