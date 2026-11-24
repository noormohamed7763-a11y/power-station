import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/providers/app_providers.dart';
import '../../admin_dashboard/domain/admin_dashboard_models.dart';
import '../data/admin_sms_repository.dart';

final AsyncNotifierProvider<AdminSmsController, SmsOutboxOverview> adminSmsControllerProvider =
    AsyncNotifierProvider<AdminSmsController, SmsOutboxOverview>(AdminSmsController.new);

final class AdminSmsController extends AsyncNotifier<SmsOutboxOverview> {
  @override
  Future<SmsOutboxOverview> build() => _loadOverview();

  Future<SmsOutboxOverview> _loadOverview() async {
    final AppResult<SmsOutboxOverview> result =
        await ref.read(adminSmsRepositoryProvider).fetchOverview();
    return switch (result) {
      AppSuccess<SmsOutboxOverview>(:final SmsOutboxOverview data) => data,
      AppFailure<SmsOutboxOverview>(:final String message) => throw StateError(message),
    };
  }

  Future<void> refresh() async {
    state = const AsyncValue<SmsOutboxOverview>.loading();
    state = await AsyncValue.guard(_loadOverview);
  }

  Future<AppResult<SmsStatusSummary>> updateSettings({
    required bool isSmsEnabled,
    required bool sendPhoneChangeAlertToOldNumber,
  }) async {
    final AppResult<SmsStatusSummary> result = await ref
        .read(adminSmsRepositoryProvider)
        .updateSettings(
          isSmsEnabled: isSmsEnabled,
          sendPhoneChangeAlertToOldNumber: sendPhoneChangeAlertToOldNumber,
        );
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<AppResult<RotatedGatewayKey>> rotateGatewayKey() async {
    final AppResult<RotatedGatewayKey> result =
        await ref.read(adminSmsRepositoryProvider).rotateGatewayKey();
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<AppResult<void>> resumeGateway() async {
    final AppResult<void> result =
        await ref.read(adminSmsRepositoryProvider).resumeGateway();
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<AppResult<int>> retryFailed() async {
    final AppResult<int> result = await ref.read(adminSmsRepositoryProvider).retryFailed();
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<AppResult<DisconnectionWarningsDispatchResult>> dispatchDisconnectionWarnings() async {
    final AppResult<DisconnectionWarningsDispatchResult> result =
        await ref.read(adminSmsRepositoryProvider).enqueueDisconnectionWarnings();
    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }
}
