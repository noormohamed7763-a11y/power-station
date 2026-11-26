import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sms_gateway_app/core/network/gateway_api_client.dart';
import 'package:sms_gateway_app/core/storage/gateway_config_storage.dart';
import 'package:sms_gateway_app/engine/sms_dispatch_engine.dart';
import 'package:sms_gateway_app/engine/sms_sender_transport.dart';

final class _NoOpApiClient implements GatewayApiClient {
  @override
  Future<GatewayResult<void>> acknowledge({
    required String serverUrl,
    required String apiKey,
    required int messageId,
    required bool sent,
    String? errorMessage,
  }) async =>
      const GatewaySuccess<void>(null);

  @override
  Future<GatewayResult<ClaimBatchResponse>> claimBatch({
    required String serverUrl,
    required String apiKey,
    int maxBatchSize = 5,
  }) async =>
      const GatewayFailure<ClaimBatchResponse>(
        code: 'STATION_LICENSE_EXPIRED',
        message: 'انتهت صلاحية ترخيص المحطة.',
      );

  @override
  Future<GatewayResult<GatewayPingInfo>> ping({
    required String serverUrl,
    required String apiKey,
  }) async =>
      const GatewayFailure<GatewayPingInfo>(
        code: 'NETWORK_ERROR',
        message: 'لا يوجد اتصال.',
      );
}

final class _DeniedPermissionTransport implements SmsSenderTransport {
  @override
  Future<bool> ensurePermissions() async => false;

  @override
  Future<List<SimSlotInfo>> getActiveSimSlots() async => const <SimSlotInfo>[];

  @override
  Future<SmsSendOutcome> sendSms({
    required String phone,
    required String body,
    int? subscriptionId,
  }) async =>
      const SmsSendFailed('غير مصرح.');
}

void main() {
  group('Phase 5 Release Hardening — Gateway Config & Permission Safety', () {
    test('GatewayConfig enforces safe defaults and strict [15, 25]s throttle bounds', () {
      const GatewayConfig defaults = GatewayConfig();
      expect(defaults.minDelaySeconds, 15);
      expect(defaults.maxDelaySeconds, 25);
      expect(defaults.simSelectionMode, SimSelectionMode.dualSimRoundRobin);
      expect(defaults.isConfigured, isFalse);

      final SmsDispatchEngine engine = SmsDispatchEngine(
        apiClient: _NoOpApiClient(),
        transport: _DeniedPermissionTransport(),
        random: Random(123),
      );

      const GatewayConfig unsafeConfig = GatewayConfig(
        serverUrl: 'https://api.station.example',
        gatewayApiKey: 'psgw_prod_key',
        minDelaySeconds: 0,
        maxDelaySeconds: 5,
      );
      for (int i = 0; i < 50; i++) {
        expect(
          engine.computeNextThrottleDelaySeconds(unsafeConfig),
          inInclusiveRange(15, 25),
        );
      }
    });

    test('SmsDispatchEngine halts safely with clear Arabic message when SMS permissions are denied',
        () async {
      final SmsDispatchEngine engine = SmsDispatchEngine(
        apiClient: _NoOpApiClient(),
        transport: _DeniedPermissionTransport(),
      );

      await engine.start(
        () => const GatewayConfig(
          serverUrl: 'https://api.station.example',
          gatewayApiKey: 'psgw_prod_key',
        ),
      );

      expect(engine.snapshot.runState, GatewayRunState.stopped);
      expect(engine.snapshot.lastNetworkError, contains('SEND_SMS'));
    });
  });
}
