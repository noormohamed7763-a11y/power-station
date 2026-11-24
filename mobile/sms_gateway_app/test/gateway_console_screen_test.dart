import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sms_gateway_app/core/network/gateway_api_client.dart';
import 'package:sms_gateway_app/core/storage/gateway_config_storage.dart';
import 'package:sms_gateway_app/engine/sms_dispatch_engine.dart';
import 'package:sms_gateway_app/engine/sms_sender_transport.dart';
import 'package:sms_gateway_app/features/gateway/presentation/gateway_controller.dart';
import 'package:sms_gateway_app/main.dart';

final class InMemoryGatewayConfigStorage implements GatewayConfigStorage {
  InMemoryGatewayConfigStorage([GatewayConfig? initial])
      : _config = initial ??
            const GatewayConfig(
              serverUrl: 'http://192.168.1.50:5000',
              gatewayApiKey: 'psgw_station_key_001',
            );

  GatewayConfig _config;

  @override
  Future<GatewayConfig> readConfig() async => _config;

  @override
  Future<void> saveConfig(GatewayConfig config) async {
    _config = config;
  }
}

final class WidgetFakeGatewayApiClient implements GatewayApiClient {
  WidgetFakeGatewayApiClient({
    this.pingResult = const GatewaySuccess<GatewayPingInfo>(
      GatewayPingInfo(
        stationId: 1,
        stationName: 'محطة النور الحديثة',
        isSmsEnabled: true,
        isGatewayPaused: false,
      ),
    ),
    List<GatewayResult<ClaimBatchResponse>>? claims,
  }) : _claims = Queue<GatewayResult<ClaimBatchResponse>>.of(
          claims ?? const <GatewayResult<ClaimBatchResponse>>[],
        );

  final GatewayResult<GatewayPingInfo> pingResult;
  final Queue<GatewayResult<ClaimBatchResponse>> _claims;

  @override
  Future<GatewayResult<GatewayPingInfo>> ping({
    required String serverUrl,
    required String apiKey,
  }) async =>
      pingResult;

  @override
  Future<GatewayResult<ClaimBatchResponse>> claimBatch({
    required String serverUrl,
    required String apiKey,
    int maxBatchSize = 5,
  }) async {
    if (_claims.isNotEmpty) {
      return _claims.removeFirst();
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
  }) async =>
      const GatewaySuccess<void>(null);
}

final class WidgetFakeSmsTransport implements SmsSenderTransport {
  WidgetFakeSmsTransport({
    SmsSendOutcome Function(String phone)? onSend,
  }) : _onSend = onSend ?? ((_) => const SmsSendSucceeded());

  final SmsSendOutcome Function(String phone) _onSend;

  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<List<SimSlotInfo>> getActiveSimSlots() async => const <SimSlotInfo>[
        SimSlotInfo(slotIndex: 0, subscriptionId: 11, carrierName: 'Sabafon'),
        SimSlotInfo(slotIndex: 1, subscriptionId: 22, carrierName: 'Yemen Mobile'),
      ];

  @override
  Future<SmsSendOutcome> sendSms({
    required String phone,
    required String body,
    int? subscriptionId,
  }) async =>
      _onSend(phone);
}

final class HoldableDelayScheduler implements DelayScheduler {
  HoldableDelayScheduler({this.holdOnWaitCall});

  final int? holdOnWaitCall;
  int _callCount = 0;
  Completer<void>? _holdCompleter;

  void releaseHold() {
    final Completer<void>? c = _holdCompleter;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  @override
  Future<bool> waitSeconds(
    int seconds, {
    required void Function(int remainingSeconds) onTick,
    required bool Function() isCancelled,
  }) async {
    _callCount++;
    onTick(seconds);
    if (holdOnWaitCall != null && _callCount >= holdOnWaitCall!) {
      _holdCompleter = Completer<void>();
      await _holdCompleter!.future;
    }
    onTick(0);
    return !isCancelled();
  }
}

void main() {
  group('GatewayConsoleScreen — Institutional RTL UI & Controls', () {
    testWidgets(
      'renders server config, Dual-SIM selector & carrier badges, and verifies connection test',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final InMemoryGatewayConfigStorage storage = InMemoryGatewayConfigStorage();
        final WidgetFakeGatewayApiClient apiClient = WidgetFakeGatewayApiClient();
        final WidgetFakeSmsTransport transport = WidgetFakeSmsTransport();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              gatewayConfigStorageProvider.overrideWithValue(storage),
              gatewayApiClientProvider.overrideWithValue(apiClient),
              smsSenderTransportProvider.overrideWithValue(transport),
              delaySchedulerProvider.overrideWithValue(HoldableDelayScheduler()),
            ],
            child: const PowerStationSmsGatewayApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Setup fields & Dual-SIM badges
        expect(find.text('رابط الخادم'), findsOneWidget);
        expect(find.text('مفتاح البوابة (X-Gateway-Key)'), findsOneWidget);
        expect(find.text('توزيع تلقائي على الشريحتين'), findsOneWidget);
        expect(find.text('الشريحة 1'), findsOneWidget);
        expect(find.text('الشريحة 2'), findsOneWidget);
        expect(find.text('SIM 1: Sabafon'), findsOneWidget);
        expect(find.text('SIM 2: Yemen Mobile'), findsOneWidget);
        expect(find.text('تشغيل البوابة'), findsOneWidget);

        // Switch SIM mode to SIM 2 and verify persistence
        await tester.tap(find.text('الشريحة 2'));
        await tester.pumpAndSettle();
        expect((await storage.readConfig()).simSelectionMode, SimSelectionMode.sim2Only);

        // Tap Test Connection and verify station header + success banner
        await tester.tap(find.text('اختبار الاتصال'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('الاتصال ناجح بمحطة "محطة النور الحديثة"'),
          findsOneWidget,
        );
        expect(
          find.text('بوابة رسائل SMS — محطة النور الحديثة'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'toggles Start/Stop, updates sent/failed counters, and renders live dispatch log entries',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final List<ClaimedGatewayMessage> batch = <ClaimedGatewayMessage>[
          ClaimedGatewayMessage(
            id: 501,
            recipientPhone: '771112223',
            messageBody: 'فاتورة استهلاك الكهرباء',
            messageType: GatewaySmsType.weeklyInvoice,
            priority: GatewaySmsPriority.normal,
            attemptCount: 1,
            createdAtUtc: DateTime.utc(2026, 11, 24, 9, 0),
          ),
          ClaimedGatewayMessage(
            id: 502,
            recipientPhone: '734445556',
            messageBody: 'سند قبض نقدي',
            messageType: GatewaySmsType.paymentReceipt,
            priority: GatewaySmsPriority.high,
            attemptCount: 1,
            createdAtUtc: DateTime.utc(2026, 11, 24, 9, 1),
          ),
        ];

        final WidgetFakeGatewayApiClient apiClient = WidgetFakeGatewayApiClient(
          claims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(isGatewayPaused: false, messages: batch),
            ),
          ],
        );

        final WidgetFakeSmsTransport transport = WidgetFakeSmsTransport(
          onSend: (String phone) => phone == '734445556'
              ? const SmsSendFailed('تعذر الإرسال لانتهاء الباقة')
              : const SmsSendSucceeded(),
        );

        // Let wait #1 pass immediately between msg 501 & 502, then hold on wait #2 so UI is live
        final HoldableDelayScheduler scheduler = HoldableDelayScheduler(holdOnWaitCall: 2);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              gatewayConfigStorageProvider.overrideWithValue(InMemoryGatewayConfigStorage()),
              gatewayApiClientProvider.overrideWithValue(apiClient),
              smsSenderTransportProvider.overrideWithValue(transport),
              delaySchedulerProvider.overrideWithValue(scheduler),
            ],
            child: const PowerStationSmsGatewayApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Start the gateway
        await tester.tap(find.text('تشغيل البوابة'));
        await tester.pump();
        await tester.pump();

        expect(find.text('إيقاف مؤقت'), findsOneWidget);
        expect(find.text('قيد التشغيل'), findsOneWidget);
        expect(find.textContaining('الإرسال التالي خلال'), findsOneWidget);

        // Live dispatch log shows both messages with SIM 1 / SIM 2, status badges, and error reason
        expect(find.text('سجل الإرسال المباشر (2)'), findsOneWidget);
        expect(find.textContaining('771112223'), findsOneWidget);
        expect(find.textContaining('734445556'), findsOneWidget);
        expect(find.text('تم الإرسال'), findsOneWidget);
        expect(find.text('فشل'), findsOneWidget);
        expect(find.text('السبب: تعذر الإرسال لانتهاء الباقة'), findsOneWidget);

        // Stop the gateway cleanly
        await tester.tap(find.text('إيقاف مؤقت'));
        scheduler.releaseHold();
        await tester.pumpAndSettle();

        expect(find.text('تشغيل البوابة'), findsOneWidget);
        expect(find.text('متوقفة'), findsOneWidget);
      },
    );

    testWidgets(
      'displays Crimson Pause Alert Banner with resume button when auto-paused',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final WidgetFakeGatewayApiClient apiClient = WidgetFakeGatewayApiClient(
          claims: <GatewayResult<ClaimBatchResponse>>[
            GatewaySuccess<ClaimBatchResponse>(
              ClaimBatchResponse(
                isGatewayPaused: true,
                messages: const <ClaimedGatewayMessage>[],
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              gatewayConfigStorageProvider.overrideWithValue(InMemoryGatewayConfigStorage()),
              gatewayApiClientProvider.overrideWithValue(apiClient),
              smsSenderTransportProvider.overrideWithValue(WidgetFakeSmsTransport()),
              delaySchedulerProvider.overrideWithValue(HoldableDelayScheduler()),
            ],
            child: const PowerStationSmsGatewayApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('تشغيل البوابة'));
        await tester.pumpAndSettle();

        expect(find.text('متوقفة مؤقتاً (تنبيه)'), findsOneWidget);
        expect(
          find.textContaining('توقفت البوابة تلقائياً بعد 5 إخفاقات متتالية أو بإيقاف من السيرفر'),
          findsOneWidget,
        );
        expect(find.text('استئناف التشغيل'), findsOneWidget);
      },
    );
  });
}
