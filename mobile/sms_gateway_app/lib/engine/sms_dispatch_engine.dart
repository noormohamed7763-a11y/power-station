import 'dart:collection';
import 'dart:math';

import '../core/network/gateway_api_client.dart';
import '../core/storage/gateway_config_storage.dart';
import 'sms_sender_transport.dart';

enum GatewayRunState {
  stopped('متوقفة'),
  running('قيد التشغيل'),
  pausedDueToFailures('متوقفة مؤقتاً (تنبيه)');

  const GatewayRunState(this.arabicLabel);
  final String arabicLabel;
}

final class GatewayDispatchLogEntry {
  const GatewayDispatchLogEntry({
    required this.messageId,
    required this.timestampUtc,
    required this.recipientPhone,
    required this.simBadge,
    required this.messageType,
    required this.priority,
    required this.succeeded,
    this.errorReason,
  });

  final int messageId;
  final DateTime timestampUtc;
  final String recipientPhone;
  final String simBadge;
  final GatewaySmsType messageType;
  final GatewaySmsPriority priority;
  final bool succeeded;
  final String? errorReason;
}

final class GatewayEngineSnapshot {
  GatewayEngineSnapshot({
    this.runState = GatewayRunState.stopped,
    this.sentCount = 0,
    this.failedCount = 0,
    this.consecutiveFailures = 0,
    this.nextDispatchCountdownSeconds = 0,
    List<SimSlotInfo> activeSimSlots = const <SimSlotInfo>[],
    this.lastHeartbeatUtc,
    this.pauseReasonArabic,
    this.lastNetworkError,
    List<GatewayDispatchLogEntry> recentLogs = const <GatewayDispatchLogEntry>[],
  })  : activeSimSlots = UnmodifiableListView<SimSlotInfo>(activeSimSlots),
        recentLogs = UnmodifiableListView<GatewayDispatchLogEntry>(recentLogs);

  final GatewayRunState runState;
  final int sentCount;
  final int failedCount;
  final int consecutiveFailures;
  final int nextDispatchCountdownSeconds;
  final UnmodifiableListView<SimSlotInfo> activeSimSlots;
  final DateTime? lastHeartbeatUtc;
  final String? pauseReasonArabic;
  final String? lastNetworkError;
  final UnmodifiableListView<GatewayDispatchLogEntry> recentLogs;

  bool get isRunning => runState == GatewayRunState.running;
  bool get isPaused => runState == GatewayRunState.pausedDueToFailures;

  GatewayEngineSnapshot copyWith({
    GatewayRunState? runState,
    int? sentCount,
    int? failedCount,
    int? consecutiveFailures,
    int? nextDispatchCountdownSeconds,
    List<SimSlotInfo>? activeSimSlots,
    DateTime? lastHeartbeatUtc,
    String? pauseReasonArabic,
    bool clearPauseReason = false,
    String? lastNetworkError,
    bool clearNetworkError = false,
    List<GatewayDispatchLogEntry>? recentLogs,
  }) =>
      GatewayEngineSnapshot(
        runState: runState ?? this.runState,
        sentCount: sentCount ?? this.sentCount,
        failedCount: failedCount ?? this.failedCount,
        consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
        nextDispatchCountdownSeconds:
            nextDispatchCountdownSeconds ?? this.nextDispatchCountdownSeconds,
        activeSimSlots: activeSimSlots ?? this.activeSimSlots,
        lastHeartbeatUtc: lastHeartbeatUtc ?? this.lastHeartbeatUtc,
        pauseReasonArabic:
            clearPauseReason ? null : (pauseReasonArabic ?? this.pauseReasonArabic),
        lastNetworkError:
            clearNetworkError ? null : (lastNetworkError ?? this.lastNetworkError),
        recentLogs: recentLogs ?? this.recentLogs,
      );
}

abstract interface class DelayScheduler {
  /// Waits [seconds] while invoking [onTick] with remaining seconds.
  /// Returns `true` if the full delay completed, or `false` if cancelled early.
  Future<bool> waitSeconds(
    int seconds, {
    required void Function(int remainingSeconds) onTick,
    required bool Function() isCancelled,
  });
}

final class RealDelayScheduler implements DelayScheduler {
  const RealDelayScheduler();

  @override
  Future<bool> waitSeconds(
    int seconds, {
    required void Function(int remainingSeconds) onTick,
    required bool Function() isCancelled,
  }) async {
    for (int remaining = seconds; remaining > 0; remaining--) {
      if (isCancelled()) {
        onTick(0);
        return false;
      }
      onTick(remaining);
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    onTick(0);
    return !isCancelled();
  }
}

/// Pure, deterministic SMS Gateway dispatch engine:
/// - Anti-spam randomized delay strictly in `[15, 25]` seconds (`15 + random.nextInt(11)`).
/// - Dual-SIM round-robin balancing (`SIM 1 -> SIM 2 -> SIM 1`) + explicit SIM lock.
/// - Automatic halt on 5 consecutive failures or server `isGatewayPaused == true`.
final class SmsDispatchEngine {
  SmsDispatchEngine({
    required GatewayApiClient apiClient,
    required SmsSenderTransport transport,
    DelayScheduler? delayScheduler,
    Random? random,
    void Function(GatewayEngineSnapshot snapshot)? onStateChanged,
    DateTime Function()? clockUtc,
  })  : _apiClient = apiClient,
        _transport = transport,
        _delayScheduler = delayScheduler ?? const RealDelayScheduler(),
        _random = random ?? Random(),
        _onStateChanged = onStateChanged,
        _clockUtc = clockUtc ?? (() => DateTime.now().toUtc());

  static const int maxConsecutiveFailures = 5;
  static const int maxLogEntries = 50;

  final GatewayApiClient _apiClient;
  final SmsSenderTransport _transport;
  final DelayScheduler _delayScheduler;
  final Random _random;
  final void Function(GatewayEngineSnapshot snapshot)? _onStateChanged;
  final DateTime Function() _clockUtc;

  GatewayEngineSnapshot _snapshot = GatewayEngineSnapshot();
  bool _stopRequested = false;
  int _roundRobinCursor = 0;
  Future<void>? _activeLoop;

  GatewayEngineSnapshot get snapshot => _snapshot;

  Future<void> refreshSimSlots() async {
    final List<SimSlotInfo> slots = await _transport.getActiveSimSlots();
    _emit(_snapshot.copyWith(activeSimSlots: slots));
  }

  /// Generates anti-spam delay strictly inside `[15, 25]` seconds.
  int computeNextThrottleDelaySeconds(GatewayConfig config) {
    final int minS = config.minDelaySeconds.clamp(15, 25);
    final int maxS = config.maxDelaySeconds.clamp(minS, 25);
    final int span = (maxS - minS) + 1;
    return minS + _random.nextInt(span);
  }

  SimSlotInfo? selectSimForNextMessage(
    List<SimSlotInfo> slots,
    SimSelectionMode mode,
  ) {
    if (slots.isEmpty) {
      return null;
    }

    switch (mode) {
      case SimSelectionMode.sim1Only:
        for (final SimSlotInfo s in slots) {
          if (s.slotIndex == 0) {
            return s;
          }
        }
        return slots.first;

      case SimSelectionMode.sim2Only:
        for (final SimSlotInfo s in slots) {
          if (s.slotIndex == 1) {
            return s;
          }
        }
        return slots.last;

      case SimSelectionMode.dualSimRoundRobin:
        if (slots.length == 1) {
          return slots.first;
        }
        final SimSlotInfo chosen = slots[_roundRobinCursor % slots.length];
        _roundRobinCursor++;
        return chosen;
    }
  }

  Future<void> start(GatewayConfig Function() configProvider) async {
    if (_snapshot.isRunning) {
      return;
    }

    final bool permitted = await _transport.ensurePermissions();
    if (!permitted) {
      _emit(
        _snapshot.copyWith(
          runState: GatewayRunState.stopped,
          lastNetworkError:
              'يرجى منح صلاحيات إرسال الرسائل وقراءة حالة الشريحة (SEND_SMS / READ_PHONE_STATE).',
        ),
      );
      return;
    }

    final List<SimSlotInfo> sims = await _transport.getActiveSimSlots();
    _stopRequested = false;
    _emit(
      _snapshot.copyWith(
        runState: GatewayRunState.running,
        consecutiveFailures: 0,
        nextDispatchCountdownSeconds: 0,
        activeSimSlots: sims,
        clearPauseReason: true,
        clearNetworkError: true,
      ),
    );

    final Future<void> loopFuture = _runLoop(configProvider);
    _activeLoop = loopFuture;
    await loopFuture;
  }

  Future<void> stop() async {
    _stopRequested = true;
    if (_snapshot.isRunning) {
      _emit(
        _snapshot.copyWith(
          runState: GatewayRunState.stopped,
          nextDispatchCountdownSeconds: 0,
        ),
      );
    }
    final Future<void>? loop = _activeLoop;
    if (loop != null) {
      await loop;
    }
  }

  void _emit(GatewayEngineSnapshot next) {
    _snapshot = next;
    _onStateChanged?.call(next);
  }

  Future<void> _runLoop(GatewayConfig Function() configProvider) async {
    while (!_stopRequested && _snapshot.isRunning) {
      final GatewayConfig config = configProvider();
      if (!config.isConfigured) {
        _stopRequested = true;
        _emit(
          _snapshot.copyWith(
            runState: GatewayRunState.stopped,
            lastNetworkError: 'يرجى إدخال رابط الخادم ومفتاح البوابة أولاً.',
          ),
        );
        return;
      }

      final GatewayResult<ClaimBatchResponse> claimResult = await _apiClient.claimBatch(
        serverUrl: config.serverUrl,
        apiKey: config.gatewayApiKey,
        maxBatchSize: 5,
      );

      if (_stopRequested) {
        break;
      }

      if (claimResult is GatewayFailure<ClaimBatchResponse>) {
        _emit(_snapshot.copyWith(lastNetworkError: claimResult.message));
        final bool keepGoing = await _waitWithCountdown(config.idlePollSeconds);
        if (!keepGoing) {
          break;
        }
        continue;
      }

      final GatewaySuccess<ClaimBatchResponse> success =
          claimResult as GatewaySuccess<ClaimBatchResponse>;
      final ClaimBatchResponse batch = success.data;
      final DateTime heartbeat =
          batch.serverTimeUtc ?? success.serverTimeUtc ?? _clockUtc();
      _emit(
        _snapshot.copyWith(
          lastHeartbeatUtc: heartbeat,
          clearNetworkError: true,
        ),
      );

      if (batch.isGatewayPaused) {
        _stopRequested = true;
        _emit(
          _snapshot.copyWith(
            runState: GatewayRunState.pausedDueToFailures,
            nextDispatchCountdownSeconds: 0,
            pauseReasonArabic:
                'توقفت البوابة تلقائياً بعد 5 إخفاقات متتالية أو بإيقاف من السيرفر — تحقق من رصيد الباقة ثم اضغط استئناف.',
          ),
        );
        return;
      }

      if (batch.messages.isEmpty) {
        final bool keepGoing = await _waitWithCountdown(config.idlePollSeconds);
        if (!keepGoing) {
          break;
        }
        continue;
      }

      final List<SimSlotInfo> currentSims = _snapshot.activeSimSlots.toList(growable: false);

      for (int i = 0; i < batch.messages.length; i++) {
        if (_stopRequested || !_snapshot.isRunning) {
          break;
        }

        final GatewayConfig liveConfig = configProvider();
        final ClaimedGatewayMessage msg = batch.messages[i];
        final SimSlotInfo? sim =
            selectSimForNextMessage(currentSims, liveConfig.simSelectionMode);

        final SmsSendOutcome sendOutcome = await _transport.sendSms(
          phone: msg.recipientPhone,
          body: msg.messageBody,
          subscriptionId: sim?.subscriptionId,
        );

        final bool sentOk = sendOutcome is SmsSendSucceeded;
        final String? failureReason =
            sendOutcome is SmsSendFailed ? sendOutcome.arabicError : null;

        await _apiClient.acknowledge(
          serverUrl: liveConfig.serverUrl,
          apiKey: liveConfig.gatewayApiKey,
          messageId: msg.id,
          sent: sentOk,
          errorMessage: failureReason,
        );

        final GatewayDispatchLogEntry logEntry = GatewayDispatchLogEntry(
          messageId: msg.id,
          timestampUtc: _clockUtc(),
          recipientPhone: msg.recipientPhone,
          simBadge: sim?.badgeLabel ?? 'SIM 1',
          messageType: msg.messageType,
          priority: msg.priority,
          succeeded: sentOk,
          errorReason: failureReason,
        );

        final List<GatewayDispatchLogEntry> updatedLogs = <GatewayDispatchLogEntry>[
          logEntry,
          ..._snapshot.recentLogs.take(maxLogEntries - 1),
        ];

        if (sentOk) {
          _emit(
            _snapshot.copyWith(
              sentCount: _snapshot.sentCount + 1,
              consecutiveFailures: 0,
              recentLogs: updatedLogs,
            ),
          );
        } else {
          final int nextConsecutive = _snapshot.consecutiveFailures + 1;
          final int nextFailed = _snapshot.failedCount + 1;

          if (nextConsecutive >= maxConsecutiveFailures) {
            _stopRequested = true;
            _emit(
              _snapshot.copyWith(
                runState: GatewayRunState.pausedDueToFailures,
                failedCount: nextFailed,
                consecutiveFailures: nextConsecutive,
                nextDispatchCountdownSeconds: 0,
                pauseReasonArabic:
                    'توقفت البوابة تلقائياً بعد 5 إخفاقات متتالية أو بإيقاف من السيرفر — تحقق من رصيد الباقة ثم اضغط استئناف.',
                recentLogs: updatedLogs,
              ),
            );
            return;
          }

          _emit(
            _snapshot.copyWith(
              failedCount: nextFailed,
              consecutiveFailures: nextConsecutive,
              recentLogs: updatedLogs,
            ),
          );
        }

        if (_stopRequested) {
          break;
        }

        // Anti-Spam Throttling: ALWAYS wait randomized [15..25] seconds before next SMS
        final int throttleSeconds = computeNextThrottleDelaySeconds(liveConfig);
        final bool completedThrottle = await _waitWithCountdown(throttleSeconds);
        if (!completedThrottle) {
          break;
        }
      }
    }

    if (_snapshot.runState == GatewayRunState.running) {
      _emit(
        _snapshot.copyWith(
          runState: GatewayRunState.stopped,
          nextDispatchCountdownSeconds: 0,
        ),
      );
    }
  }

  Future<bool> _waitWithCountdown(int seconds) => _delayScheduler.waitSeconds(
        seconds,
        onTick: (int remaining) {
          if (_snapshot.isRunning) {
            _emit(_snapshot.copyWith(nextDispatchCountdownSeconds: remaining));
          }
        },
        isCancelled: () => _stopRequested || !_snapshot.isRunning,
      );
}
