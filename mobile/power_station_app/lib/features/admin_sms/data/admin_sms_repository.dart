import 'dart:collection';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/network/api_client.dart';
import '../../admin_dashboard/data/admin_repository.dart';
import '../../admin_dashboard/domain/admin_dashboard_models.dart';

final class SmsOutboxMessageItem {
  const SmsOutboxMessageItem({
    required this.id,
    required this.recipientPhone,
    required this.messageBody,
    required this.messageType,
    required this.priority,
    required this.status,
    required this.attemptCount,
    required this.createdAtUtc,
    this.subscriberId,
    this.lastError,
    this.sentAtUtc,
  });

  final int id;
  final int? subscriberId;
  final String recipientPhone;
  final String messageBody;
  final SmsMessageType messageType;
  final SmsPriority priority;
  final SmsStatus status;
  final int attemptCount;
  final String? lastError;
  final DateTime createdAtUtc;
  final DateTime? sentAtUtc;
}

final class SmsOutboxOverview {
  SmsOutboxOverview({
    required this.summary,
    List<SmsOutboxMessageItem> recentMessages = const <SmsOutboxMessageItem>[],
  }) : recentMessages = UnmodifiableListView<SmsOutboxMessageItem>(recentMessages);

  final SmsStatusSummary summary;
  final UnmodifiableListView<SmsOutboxMessageItem> recentMessages;
}

final class RotatedGatewayKey {
  const RotatedGatewayKey({
    required this.plaintextApiKey,
    required this.generatedAtUtc,
  });

  final String plaintextApiKey;
  final DateTime generatedAtUtc;
}

final class DisconnectionWarningsDispatchResult {
  const DisconnectionWarningsDispatchResult({
    required this.enqueuedCount,
    required this.skippedAlreadyQueuedCount,
  });

  final int enqueuedCount;
  final int skippedAlreadyQueuedCount;
}

abstract interface class AdminSmsDataSource {
  Future<AppResult<SmsOutboxOverview>> fetchOverview({
    SmsStatus? statusFilter,
    int take = 50,
  });

  Future<AppResult<SmsStatusSummary>> updateSettings({
    required bool isSmsEnabled,
    required bool sendPhoneChangeAlertToOldNumber,
  });

  Future<AppResult<RotatedGatewayKey>> rotateGatewayKey();

  Future<AppResult<void>> resumeGateway();

  Future<AppResult<int>> retryFailed();

  Future<AppResult<DisconnectionWarningsDispatchResult>> enqueueDisconnectionWarnings();
}

final class AdminSmsRepository implements AdminSmsDataSource {
  const AdminSmsRepository(this._apiClient);

  final PowerStationApiClient _apiClient;

  @override
  Future<AppResult<SmsOutboxOverview>> fetchOverview({
    SmsStatus? statusFilter,
    int take = 50,
  }) async {
    final Map<String, Object?> query = <String, Object?>{
      'take': take,
      if (statusFilter != null) 'status': statusFilter.code,
    };

    final AppResult<Object?> result = await _apiClient.getJson(
      '/api/v1/admin/sms/overview',
      queryParameters: query,
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<SmsOutboxOverview>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          final SmsStatusSummary summary =
              AdminRepository.parseSmsStatusSummary(map['summary']);

          final List<SmsOutboxMessageItem> messages = <SmsOutboxMessageItem>[];
          final Object? rawMessages = map['recentMessages'];
          if (rawMessages is List<Object?>) {
            for (final Object? item in rawMessages) {
              if (item is Map<String, Object?>) {
                messages.add(
                  SmsOutboxMessageItem(
                    id: _asInt(item['id']) ?? 0,
                    subscriberId: _asInt(item['subscriberId']),
                    recipientPhone: (item['recipientPhone'] as String?) ?? '',
                    messageBody: (item['messageBody'] as String?) ?? '',
                    messageType: SmsMessageType.fromCode(_asInt(item['messageType']) ?? 1),
                    priority: SmsPriority.fromCode(_asInt(item['priority']) ?? 3),
                    status: SmsStatus.fromCode(_asInt(item['status']) ?? 0),
                    attemptCount: _asInt(item['attemptCount']) ?? 0,
                    lastError: item['lastError'] as String?,
                    createdAtUtc:
                        _parseDateTime(item['createdAtUtc']) ?? DateTime.now().toUtc(),
                    sentAtUtc: _parseDateTime(item['sentAtUtc']),
                  ),
                );
              }
            }
          }

          return AppSuccess<SmsOutboxOverview>(
            SmsOutboxOverview(summary: summary, recentMessages: messages),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  @override
  Future<AppResult<SmsStatusSummary>> updateSettings({
    required bool isSmsEnabled,
    required bool sendPhoneChangeAlertToOldNumber,
  }) async {
    final AppResult<Object?> result = await _apiClient.putJson(
      '/api/v1/admin/sms/settings',
      body: <String, Object?>{
        'isSmsEnabled': isSmsEnabled,
        'sendPhoneChangeAlertToOldNumber': sendPhoneChangeAlertToOldNumber,
      },
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<SmsStatusSummary>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) =>
        AppSuccess<SmsStatusSummary>(
          AdminRepository.parseSmsStatusSummary(data),
          serverTimeUtc: serverTimeUtc,
        ),
    };
  }

  @override
  Future<AppResult<RotatedGatewayKey>> rotateGatewayKey() async {
    final AppResult<Object?> result =
        await _apiClient.postJson('/api/v1/admin/sms/gateway-key/rotate');

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<RotatedGatewayKey>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          return AppSuccess<RotatedGatewayKey>(
            RotatedGatewayKey(
              plaintextApiKey: (map['plaintextApiKey'] as String?) ?? '',
              generatedAtUtc:
                  _parseDateTime(map['generatedAtUtc']) ?? DateTime.now().toUtc(),
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  @override
  Future<AppResult<void>> resumeGateway() async {
    final AppResult<Object?> result =
        await _apiClient.postJson('/api/v1/admin/sms/gateway/resume');
    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<void>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final DateTime? serverTimeUtc) =>
        AppSuccess<void>(null, serverTimeUtc: serverTimeUtc),
    };
  }

  @override
  Future<AppResult<int>> retryFailed() async {
    final AppResult<Object?> result =
        await _apiClient.postJson('/api/v1/admin/sms/retry-failed');
    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<int>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) =>
        AppSuccess<int>(_asInt(data) ?? 0, serverTimeUtc: serverTimeUtc),
    };
  }

  @override
  Future<AppResult<DisconnectionWarningsDispatchResult>> enqueueDisconnectionWarnings() async {
    final AppResult<Object?> result =
        await _apiClient.postJson('/api/v1/admin/sms/disconnection-warnings');

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<DisconnectionWarningsDispatchResult>(
          code: code,
          message: message,
          statusCode: statusCode,
        ),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          return AppSuccess<DisconnectionWarningsDispatchResult>(
            DisconnectionWarningsDispatchResult(
              enqueuedCount: _asInt(map['enqueuedCount']) ?? 0,
              skippedAlreadyQueuedCount: _asInt(map['skippedAlreadyQueuedCount']) ?? 0,
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static DateTime? _parseDateTime(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
}
