import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/gateway_api_client.dart';
import '../../../core/storage/gateway_config_storage.dart';
import '../../../engine/sms_dispatch_engine.dart';
import '../../../engine/sms_sender_transport.dart';

final Provider<GatewayApiClient> gatewayApiClientProvider = Provider<GatewayApiClient>(
  (Ref ref) => DioGatewayApiClient(),
);

final Provider<GatewayConfigStorage> gatewayConfigStorageProvider =
    Provider<GatewayConfigStorage>(
  (Ref ref) => const SecureGatewayConfigStorage(),
);

final Provider<SmsSenderTransport> smsSenderTransportProvider =
    Provider<SmsSenderTransport>(
  (Ref ref) => const MethodChannelSmsTransport(),
);

final Provider<DelayScheduler> delaySchedulerProvider = Provider<DelayScheduler>(
  (Ref ref) => const RealDelayScheduler(),
);

final class GatewayUiState {
  GatewayUiState({
    this.config = const GatewayConfig(),
    GatewayEngineSnapshot? engine,
    this.stationName,
    this.isTestingConnection = false,
    this.feedbackMessage,
    this.feedbackIsError = false,
  }) : engine = engine ?? GatewayEngineSnapshot();

  final GatewayConfig config;
  final GatewayEngineSnapshot engine;
  final String? stationName;
  final bool isTestingConnection;
  final String? feedbackMessage;
  final bool feedbackIsError;

  GatewayUiState copyWith({
    GatewayConfig? config,
    GatewayEngineSnapshot? engine,
    String? stationName,
    bool? isTestingConnection,
    String? feedbackMessage,
    bool clearFeedback = false,
    bool? feedbackIsError,
  }) =>
      GatewayUiState(
        config: config ?? this.config,
        engine: engine ?? this.engine,
        stationName: stationName ?? this.stationName,
        isTestingConnection: isTestingConnection ?? this.isTestingConnection,
        feedbackMessage: clearFeedback ? null : (feedbackMessage ?? this.feedbackMessage),
        feedbackIsError: feedbackIsError ?? this.feedbackIsError,
      );
}

final NotifierProvider<GatewayController, GatewayUiState> gatewayControllerProvider =
    NotifierProvider<GatewayController, GatewayUiState>(GatewayController.new);

final class GatewayController extends Notifier<GatewayUiState> {
  late SmsDispatchEngine _engine;

  @override
  GatewayUiState build() {
    _engine = SmsDispatchEngine(
      apiClient: ref.watch(gatewayApiClientProvider),
      transport: ref.watch(smsSenderTransportProvider),
      delayScheduler: ref.watch(delaySchedulerProvider),
      onStateChanged: (GatewayEngineSnapshot snap) {
        state = state.copyWith(engine: snap);
      },
    );

    ref.onDispose(() {
      unawaited(_engine.stop());
    });

    return GatewayUiState();
  }

  Future<void> initialize() async {
    final GatewayConfig loaded =
        await ref.read(gatewayConfigStorageProvider).readConfig();
    state = state.copyWith(config: loaded);
    await _engine.refreshSimSlots();
  }

  Future<void> saveSettings({
    required String serverUrl,
    required String apiKey,
    SimSelectionMode? simMode,
  }) async {
    final GatewayConfig updated = state.config.copyWith(
      serverUrl: serverUrl.trim(),
      gatewayApiKey: apiKey.trim(),
      simSelectionMode: simMode ?? state.config.simSelectionMode,
    );
    await ref.read(gatewayConfigStorageProvider).saveConfig(updated);
    state = state.copyWith(
      config: updated,
      feedbackMessage: 'تم حفظ إعدادات البوابة بنجاح.',
      feedbackIsError: false,
    );
  }

  Future<void> setSimSelectionMode(SimSelectionMode mode) async {
    final GatewayConfig updated = state.config.copyWith(simSelectionMode: mode);
    await ref.read(gatewayConfigStorageProvider).saveConfig(updated);
    state = state.copyWith(config: updated);
  }

  Future<void> testConnection({
    required String serverUrl,
    required String apiKey,
  }) async {
    if (serverUrl.trim().isEmpty || apiKey.trim().isEmpty) {
      state = state.copyWith(
        feedbackMessage: 'يرجى إدخال رابط الخادم ومفتاح البوابة أولاً.',
        feedbackIsError: true,
      );
      return;
    }

    state = state.copyWith(isTestingConnection: true, clearFeedback: true);

    final GatewayResult<GatewayPingInfo> result =
        await ref.read(gatewayApiClientProvider).ping(
              serverUrl: serverUrl,
              apiKey: apiKey,
            );

    switch (result) {
      case GatewaySuccess<GatewayPingInfo>(:final GatewayPingInfo data):
        state = state.copyWith(
          isTestingConnection: false,
          stationName: data.stationName,
          feedbackMessage:
              'الاتصال ناجح بمحطة "${data.stationName}" (${data.isSmsEnabled ? 'خدمة SMS مفعلة' : 'خدمة SMS متوقفة بالإعدادات'}).',
          feedbackIsError: false,
        );
      case GatewayFailure<GatewayPingInfo>(:final String message):
        state = state.copyWith(
          isTestingConnection: false,
          feedbackMessage: message,
          feedbackIsError: true,
        );
    }
  }

  Future<void> startGateway() async {
    await _engine.start(() => state.config);
  }

  Future<void> stopGateway() async {
    await _engine.stop();
  }
}
