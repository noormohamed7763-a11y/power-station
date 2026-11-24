import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sms_gateway_app/core/network/gateway_api_client.dart';
import 'package:sms_gateway_app/core/storage/gateway_config_storage.dart';
import 'package:sms_gateway_app/engine/sms_dispatch_engine.dart';
import 'package:sms_gateway_app/engine/sms_sender_transport.dart';

final class RecordedAck {
  const RecordedAck({
    required this.messageId,
    required this.sent,
    this.errorMessage,
  });

  final int messageId;
  final bool sent;
  final String? errorMessage;
}

final class RecordedSmsSend {
  const RecordedSmsSend({
    required this.phone,
    required this.body,
    required this.subscriptionId,
  });

  final String phone;
  final String body;
  final int? subscriptionId;
}

final class FakeGatewayApiClient implements GatewayApiClient {
  FakeGatewayApiClient({
    List<GatewayResult<ClaimBatchResponse>>? queuedClaims,
  }) : _queuedClaims = Queue<GatewayResult<ClaimBatchResponse>>.of(
          queuedClaims ?? const <GatewayResult<ClaimBatchResponse>>[],
        );

  final Queue<GatewayResult<ClaimBatchResponse>> _queuedClaims;
  final List<RecordedAck> acks = <RecordedAck>[];
  int claimCalls = 0;

  @override
  Future<GatewayResult<GatewayPingInfo>> ping({
    required String serverUrl,
    required String apiKey,
  }) async =>
      const GatewaySuccess<GatewayPingInfo>(
        GatewayPingInfo(
          stationId: 1,
          stationName: 'محطة النور',
          isSmsEnabled: true,
          isGatewayPaused: false,
        ),
      );

  @override
  Future<GatewayResult<ClaimBatchResponse>> claimBatch({
    required String serverUrl,
    required String apiKey,
    int maxBatchSize = 5,
  }) async {
    claimCalls++;
    if (_queuedClaims.isNotEmpty) {
      return _queuedClaims.removeFirst();
    }
    return GatewaySuccess<ClaimBatchResponse>(
      ClaimBatchResponse(
        isGatewayPaused: false,
        messages: const <ClaimedGatewayMessage>[],
      ),
    );
  }

  @override
  Future<GatewayResult<void>> acknowledge({
    required String serverUrl,
    required String apiKey,
    required int messageId,
    required bool sent,
    String? errorMessage,
  }) async {
    acks.add(
      RecordedAck(
        messageId: messageId,
        sent: sent,
        errorMessage: errorMessage,
      ),
    );
    return const GatewaySuccess<void>(null);
  }
}

final class FakeSmsSenderTransport implements SmsSenderTransport {
  FakeSmsSenderTransport({
    this.permissionsGranted = true,
    List<SimSlotInfo>? simSlots,
    SmsSendOutcome Function(RecordedSmsSend attempt)? outcomeBuilder,
  })  : _simSlots = simSlots ??
            const <SimSlotInfo>[
              SimSlotInfo(slotIndex: 0, subscriptionId: 101, carrierName: 'Sabafon'),
              SimSlotInfo(slotIndex: 1, subscriptionId: 202, carrierName: 'Yemen Mobile'),
            ],
        _outcomeBuilder = outcomeBuilder ?? ((_) => const SmsSendSucceeded());

  final bool permissionsGranted;
  final List<SimSlotInfo> _simSlots;
  final SmsSendOutcome Function(RecordedSmsSend attempt) _outcomeBuilder;
  final List<RecordedSmsSend> sentAttempts = <RecordedSmsSend>[];

  @override
  Future<bool> ensurePermissions() async => permissionsGranted;

  @override
  Future<List<SimSlotInfo>> getActiveSimSlots() async => _simSlots;

  @override
  Future<SmsSendOutcome> sendSms({
    required String phone,
    required String body,
    int? subscriptionId,
  }) async {
    final RecordedSmsSend attempt = RecordedSmsSend(
      phone: phone,
      body: body,
      subscriptionId: subscriptionId,
    );
    sentAttempts.add(attempt);
    return _outcomeBuilder(attempt);
  }
}

final class FakeDelayScheduler implements DelayScheduler {
  FakeDelayScheduler({this.onWaitCallback});

  final Future<void> Function(int waitCallIndex, int seconds)? onWaitCallback;
  final List<int> recordedDelays = <int>[];

  @override
  Future<bool> waitSeconds(
    int seconds, {
    required void Function(int remainingSeconds) onTick,
    required bool Function() isCancelled,
  }) async {
    recordedDelays.add(seconds);
    final int callIndex = recordedDelays.length;
    onTick(seconds);
    if (onWaitCallback != null) {
      await onWaitCallback!(callIndex, seconds);
    }
    if (isCancelled()) {
      onTick(0);
      return false;
    }
    onTick(0);
    return true;
  }
}

ClaimedGatewayMessage _buildMessage(
  int id, {
  String phone = '771234567',
  GatewaySmsType type = GatewaySmsType.weeklyInvoice,
  GatewaySmsPriority priority = GatewaySmsPriority.normal,
}) =>
    ClaimedGatewayMessage(
      id: id,
      recipientPhone: phone,
      messageBody: 'فاتورة رقم $id',
      messageType: type,
      priority: priority,
      attemptCount: 1,
      createdAtUtc: DateTime.utc(2026, 11, 24, 10, 0),
    );

const GatewayConfig _validConfig = GatewayConfig(
  serverUrl: 'http://192.168.1.10:5000',
  gatewayApiKey: 'psgw_live_secret_key',
  idlePollSeconds: 99,
);

void main() {
  group('SmsDispatchEngine — Anti-Spam Throttling & Dual-SIM Dispatch', () {
    test(
      'enforces randomized anti-spam delay strictly inside [15, 25] seconds across batches',
      () async {
        final List<ClaimedGatewayMessage> batch1 = List<ClaimedGatewayMessage>.generate(
          5,
          (int i) => _buildMessage(i + 1),
        );
        final List<ClaimedGatewayMessage> batch2 = List<ClaimedGatewayMessage>.generate(
          5,
          (int i) => _buildMessage(i + 6),
        );

        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: batch1),
            ),
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: batch2),
            ),
          ],
        );
        final FakeSmsSenderTransport transport = FakeSmsSenderTransport();
        late SmsDispatchEngine engine;

        final FakeDelayScheduler scheduler = FakeDelayScheduler(
          onWaitCallback: (int callIndex, int seconds) async {
            // Stop cleanly once the idle poll (99s) is reached after the 10 messages
            if (seconds == 99) {
              unawaited(engine.stop());
            }
          },
        );

        engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: scheduler,
          random: Random(42),
        );

        await engine.start(() => _validConfig);

        expect(transport.sentAttempts.length, 10);
        // First 10 recorded delays are inter-message anti-spam throttles; 11th is idle poll (99s)
        final List<int> throttleDelays = scheduler.recordedDelays.take(10).toList();
        expect(throttleDelays.length, 10);
        for (final int delay in throttleDelays) {
          expect(delay, greaterThanOrEqualTo(15));
          expect(delay, lessThanOrEqualTo(25));
        }
        // Randomized values should not be constant
        expect(throttleDelays.toSet().length, greaterThan(2));

        // Direct clamp verification even if config attempts out-of-range bounds
        const GatewayConfig extremeConfig = GatewayConfig(
          serverUrl: 'http://192.168.1.10:5000',
          gatewayApiKey: 'psgw_test',
          minDelaySeconds: 1,
          maxDelaySeconds: 120,
        );
        for (int i = 0; i < 100; i++) {
          final int sample = engine.computeNextThrottleDelaySeconds(extremeConfig);
          expect(sample, inInclusiveRange(15, 25));
        }
      },
    );

    test(
      'balances Dual-SIM in round-robin (SIM 1 -> SIM 2 -> SIM 1 -> SIM 2) and honors single-SIM locks',
      () async {
        final List<ClaimedGatewayMessage> fourMessages = List<ClaimedGatewayMessage>.generate(
          4,
          (int i) => _buildMessage(i + 1),
        );

        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: fourMessages),
            ),
          ],
        );
        final FakeSmsSenderTransport transport = FakeSmsSenderTransport();
        late SmsDispatchEngine engine;

        final FakeDelayScheduler scheduler = FakeDelayScheduler(
          onWaitCallback: (_, int seconds) async {
            if (seconds == 99) {
              unawaited(engine.stop());
            }
          },
        );

        engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: scheduler,
          random: Random(7),
        );

        await engine.start(
          () => _validConfig.copyWith(
            simSelectionMode: SimSelectionMode.dualSimRoundRobin,
          ),
        );

        expect(
          transport.sentAttempts.map((RecordedSmsSend s) => s.subscriptionId).toList(),
          <int?>[101, 202, 101, 202],
        );
        // Recent logs are reverse-chronological (newest first: msg 4=SIM 2, 3=SIM 1, 2=SIM 2, 1=SIM 1)
        expect(
          engine.snapshot.recentLogs.map((GatewayDispatchLogEntry l) => l.simBadge).toList(),
          <String>['SIM 2', 'SIM 1', 'SIM 2', 'SIM 1'],
        );

        // Verify explicit single-SIM locks
        const List<SimSlotInfo> dualSlots = <SimSlotInfo>[
          SimSlotInfo(slotIndex: 0, subscriptionId: 101, carrierName: 'Sabafon'),
          SimSlotInfo(slotIndex: 1, subscriptionId: 202, carrierName: 'Yemen Mobile'),
        ];
        expect(
          engine.selectSimForNextMessage(dualSlots, SimSelectionMode.sim1Only)?.subscriptionId,
          101,
        );
        expect(
          engine.selectSimForNextMessage(dualSlots, SimSelectionMode.sim2Only)?.subscriptionId,
          202,
        );
      },
    );

    test(
      'executes Claim -> SendSms -> Ack flow and records accurate sent/failed counters',
      () async {
        final List<ClaimedGatewayMessage> messages = <ClaimedGatewayMessage>[
          _buildMessage(10, phone: '770000001', priority: GatewaySmsPriority.critical),
          _buildMessage(11, phone: '730000002', type: GatewaySmsType.paymentReceipt),
          _buildMessage(12, phone: '710000003'),
        ];

        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(
                isGatewayPaused: false,
                messages: messages,
                serverTimeUtc: DateTime.utc(2026, 11, 24, 12, 30),
              ),
              serverTimeUtc: DateTime.utc(2026, 11, 24, 12, 30),
            ),
          ],
        );

        final FakeSmsSenderTransport transport = FakeSmsSenderTransport(
          outcomeBuilder: (RecordedSmsSend attempt) => attempt.phone == '730000002'
              ? const SmsSendFailed('فشل الإرسال لعدم كفاية الرصيد.')
              : const SmsSendSucceeded(),
        );

        late SmsDispatchEngine engine;
        final FakeDelayScheduler scheduler = FakeDelayScheduler(
          onWaitCallback: (int waitCallIndex, _) async {
            // Stop right after the 3 messages finish so no 2nd empty claim overwrites heartbeat
            if (waitCallIndex == 3) {
              unawaited(engine.stop());
            }
          },
        );

        engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: scheduler,
          random: Random(99),
        );

        await engine.start(() => _validConfig);

        expect(apiClient.acks.length, 3);
        expect(apiClient.acks[0].messageId, 10);
        expect(apiClient.acks[0].sent, isTrue);
        expect(apiClient.acks[0].errorMessage, isNull);

        expect(apiClient.acks[1].messageId, 11);
        expect(apiClient.acks[1].sent, isFalse);
        expect(apiClient.acks[1].errorMessage, 'فشل الإرسال لعدم كفاية الرصيد.');

        expect(apiClient.acks[2].messageId, 12);
        expect(apiClient.acks[2].sent, isTrue);

        expect(engine.snapshot.sentCount, 2);
        expect(engine.snapshot.failedCount, 1);
        // Message #12 succeeded after message #11 failed, resetting consecutiveFailures to 0
        expect(engine.snapshot.consecutiveFailures, 0);
        expect(engine.snapshot.lastHeartbeatUtc, DateTime.utc(2026, 11, 24, 12, 30));
      },
    );

    test(
      'auto-pauses immediately after 5 consecutive failures without dispatching a 6th SMS',
      () async {
        final List<ClaimedGatewayMessage> batch1 = List<ClaimedGatewayMessage>.generate(
          4,
          (int i) => _buildMessage(i + 1),
        );
        final List<ClaimedGatewayMessage> batch2 = List<ClaimedGatewayMessage>.generate(
          3,
          (int i) => _buildMessage(i + 5),
        );

        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: batch1),
            ),
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: batch2),
            ),
          ],
        );

        final FakeSmsSenderTransport transport = FakeSmsSenderTransport(
          outcomeBuilder: (_) => const SmsSendFailed('لا توجد خدمة شبكة الجوال.'),
        );

        final SmsDispatchEngine engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: FakeDelayScheduler(),
          random: Random(11),
        );

        await engine.start(() => _validConfig);

        // Exactly 5 attempts executed; messages 6 and 7 in batch2 were NEVER sent
        expect(transport.sentAttempts.length, 5);
        expect(apiClient.acks.length, 5);
        expect(engine.snapshot.runState, GatewayRunState.pausedDueToFailures);
        expect(engine.snapshot.failedCount, 5);
        expect(engine.snapshot.consecutiveFailures, 5);
        expect(engine.snapshot.pauseReasonArabic, contains('5 إخفاقات متتالية'));
      },
    );

    test(
      'auto-pauses immediately when server returns isGatewayPaused == true without sending SMS',
      () async {
        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(
                isGatewayPaused: true,
                messages: <ClaimedGatewayMessage>[_buildMessage(1)],
              ),
            ),
          ],
        );

        final FakeSmsSenderTransport transport = FakeSmsSenderTransport();
        final SmsDispatchEngine engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: FakeDelayScheduler(),
        );

        await engine.start(() => _validConfig);

        expect(transport.sentAttempts, isEmpty);
        expect(engine.snapshot.runState, GatewayRunState.pausedDueToFailures);
        expect(engine.snapshot.isPaused, isTrue);
      },
    );

    test(
      'stops cleanly mid-countdown without dispatching remaining messages or stray network calls',
      () async {
        final List<ClaimedGatewayMessage> threeMessages = <ClaimedGatewayMessage>[
          _buildMessage(101),
          _buildMessage(102),
          _buildMessage(103),
        ];

        final FakeGatewayApiClient apiClient = FakeGatewayApiClient(
          queuedClaims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: threeMessages),
            ),
          ],
        );

        final FakeSmsSenderTransport transport = FakeSmsSenderTransport();
        late SmsDispatchEngine engine;

        final FakeDelayScheduler scheduler = FakeDelayScheduler(
          onWaitCallback: (int waitCallIndex, _) async {
            if (waitCallIndex == 1) {
              // User presses Stop during the anti-spam countdown after message #101
              unawaited(engine.stop());
            }
          },
        );

        engine = SmsDispatchEngine(
          apiClient: apiClient,
          transport: transport,
          delayScheduler: scheduler,
          random: Random(3),
        );

        await engine.start(() => _validConfig);

        expect(apiClient.claimCalls, 1);
        expect(transport.sentAttempts.length, 1);
        expect(apiClient.acks.length, 1);
        expect(apiClient.acks.single.messageId, 101);
        expect(engine.snapshot.runState, GatewayRunState.stopped);
        expect(engine.snapshot.nextDispatchCountdownSeconds, 0);
      },
    );
  });
}
