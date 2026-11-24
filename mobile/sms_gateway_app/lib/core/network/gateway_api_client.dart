import 'dart:collection';

import 'package:dio/dio.dart';

sealed class GatewayResult<T> {
  const GatewayResult();
}

final class GatewaySuccess<T> extends GatewayResult<T> {
  const GatewaySuccess(this.data, {this.serverTimeUtc});

  final T data;
  final DateTime? serverTimeUtc;
}

final class GatewayFailure<T> extends GatewayResult<T> {
  const GatewayFailure({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;
}

enum GatewaySmsType {
  weeklyInvoice(1, 'فاتورة أسبوعية'),
  paymentReceipt(2, 'سند قبض'),
  disconnectionWarning(3, 'إنذار فصل'),
  phoneChangeAlert(4, 'تنبيه تغيير هاتف');

  const GatewaySmsType(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static GatewaySmsType fromCode(int code) => switch (code) {
        1 => GatewaySmsType.weeklyInvoice,
        2 => GatewaySmsType.paymentReceipt,
        3 => GatewaySmsType.disconnectionWarning,
        4 => GatewaySmsType.phoneChangeAlert,
        _ => GatewaySmsType.weeklyInvoice,
      };
}

enum GatewaySmsPriority {
  critical(1, 'حرج'),
  high(2, 'مرتفع'),
  normal(3, 'عادي');

  const GatewaySmsPriority(this.code, this.arabicLabel);
  final int code;
  final String arabicLabel;

  static GatewaySmsPriority fromCode(int code) => switch (code) {
        1 => GatewaySmsPriority.critical,
        2 => GatewaySmsPriority.high,
        3 => GatewaySmsPriority.normal,
        _ => GatewaySmsPriority.normal,
      };
}

final class ClaimedGatewayMessage {
  const ClaimedGatewayMessage({
    required this.id,
    required this.recipientPhone,
    required this.messageBody,
    required this.messageType,
    required this.priority,
    required this.attemptCount,
    required this.createdAtUtc,
  });

  final int id;
  final String recipientPhone;
  final String messageBody;
  final GatewaySmsType messageType;
  final GatewaySmsPriority priority;
  final int attemptCount;
  final DateTime createdAtUtc;
}

final class ClaimBatchResponse {
  ClaimBatchResponse({
    required this.isGatewayPaused,
    required List<ClaimedGatewayMessage> messages,
    this.serverTimeUtc,
  }) : messages = UnmodifiableListView<ClaimedGatewayMessage>(messages);

  final bool isGatewayPaused;
  final UnmodifiableListView<ClaimedGatewayMessage> messages;
  final DateTime? serverTimeUtc;
}

final class GatewayPingInfo {
  const GatewayPingInfo({
    required this.stationId,
    required this.stationName,
    required this.isSmsEnabled,
    required this.isGatewayPaused,
    this.serverTimeUtc,
  });

  final int stationId;
  final String stationName;
  final bool isSmsEnabled;
  final bool isGatewayPaused;
  final DateTime? serverTimeUtc;
}

abstract interface class GatewayApiClient {
  Future<GatewayResult<GatewayPingInfo>> ping({
    required String serverUrl,
    required String apiKey,
  });

  Future<GatewayResult<ClaimBatchResponse>> claimBatch({
    required String serverUrl,
    required String apiKey,
    int maxBatchSize = 5,
  });

  Future<GatewayResult<void>> acknowledge({
    required String serverUrl,
    required String apiKey,
    required int messageId,
    required bool sent,
    String? errorMessage,
  });
}

final class DioGatewayApiClient implements GatewayApiClient {
  DioGatewayApiClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 20),
                headers: const <String, Object?>{
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  static const String gatewayHeaderName = 'X-Gateway-Key';

  final Dio _dio;

  @override
  Future<GatewayResult<GatewayPingInfo>> ping({
    required String serverUrl,
    required String apiKey,
  }) =>
      _execute<GatewayPingInfo>(
        request: () => _dio.get<Object?>(
          '${_cleanBaseUrl(serverUrl)}/api/v1/sms-gateway/ping',
          options: Options(headers: <String, Object?>{gatewayHeaderName: apiKey.trim()}),
        ),
        mapper: (Object? raw, DateTime? serverTimeUtc) {
          final Map<String, Object?> map =
              raw is Map<String, Object?> ? raw : const <String, Object?>{};
          return GatewayPingInfo(
            stationId: _asInt(map['stationId']) ?? 0,
            stationName: (map['stationName'] as String?) ?? '',
            isSmsEnabled: map['isSmsEnabled'] == true,
            isGatewayPaused: map['isGatewayPaused'] == true,
            serverTimeUtc: serverTimeUtc,
          );
        },
      );

  @override
  Future<GatewayResult<ClaimBatchResponse>> claimBatch({
    required String serverUrl,
    required String apiKey,
    int maxBatchSize = 5,
  }) =>
      _execute<ClaimBatchResponse>(
        request: () => _dio.post<Object?>(
          '${_cleanBaseUrl(serverUrl)}/api/v1/sms-gateway/claim',
          data: <String, Object?>{'maxBatchSize': maxBatchSize},
          options: Options(headers: <String, Object?>{gatewayHeaderName: apiKey.trim()}),
        ),
        mapper: (Object? raw, DateTime? serverTimeUtc) {
          final Map<String, Object?> map =
              raw is Map<String, Object?> ? raw : const <String, Object?>{};
          final List<ClaimedGatewayMessage> list = <ClaimedGatewayMessage>[];
          final Object? rawMsgs = map['messages'];
          if (rawMsgs is List<Object?>) {
            for (final Object? item in rawMsgs) {
              if (item is Map<String, Object?>) {
                list.add(
                  ClaimedGatewayMessage(
                    id: _asInt(item['id']) ?? 0,
                    recipientPhone: (item['recipientPhone'] as String?) ?? '',
                    messageBody: (item['messageBody'] as String?) ?? '',
                    messageType: GatewaySmsType.fromCode(_asInt(item['messageType']) ?? 1),
                    priority: GatewaySmsPriority.fromCode(_asInt(item['priority']) ?? 3),
                    attemptCount: _asInt(item['attemptCount']) ?? 1,
                    createdAtUtc:
                        _parseDateTime(item['createdAtUtc']) ?? DateTime.now().toUtc(),
                  ),
                );
              }
            }
          }
          return ClaimBatchResponse(
            isGatewayPaused: map['isGatewayPaused'] == true,
            messages: list,
            serverTimeUtc: serverTimeUtc,
          );
        },
      );

  @override
  Future<GatewayResult<void>> acknowledge({
    required String serverUrl,
    required String apiKey,
    required int messageId,
    required bool sent,
    String? errorMessage,
  }) =>
      _execute<void>(
        request: () => _dio.post<Object?>(
          '${_cleanBaseUrl(serverUrl)}/api/v1/sms-gateway/$messageId/ack',
          data: <String, Object?>{
            'sent': sent,
            'errorMessage': errorMessage,
          },
          options: Options(headers: <String, Object?>{gatewayHeaderName: apiKey.trim()}),
        ),
        mapper: (_, _) {},
      );

  Future<GatewayResult<T>> _execute<T>({
    required Future<Response<Object?>> Function() request,
    required T Function(Object? data, DateTime? serverTimeUtc) mapper,
  }) async {
    try {
      final Response<Object?> response = await request();
      return _parseEnvelope<T>(response.data, mapper, statusCode: response.statusCode);
    } on DioException catch (ex) {
      final Response<Object?>? errResp = ex.response;
      if (errResp != null && errResp.data is Map<String, Object?>) {
        return _parseEnvelope<T>(errResp.data, mapper, statusCode: errResp.statusCode);
      }
      return GatewayFailure<T>(
        code: 'NETWORK_ERROR',
        message: 'تعذر الاتصال بخادم المحطة. يرجى التحقق من الرابط والاتصال بالإنترنت.',
        statusCode: errResp?.statusCode,
      );
    }
  }

  static GatewayResult<T> _parseEnvelope<T>(
    Object? rawEnvelope,
    T Function(Object? data, DateTime? serverTimeUtc) mapper, {
    int? statusCode,
  }) {
    if (rawEnvelope is! Map<String, Object?>) {
      return GatewayFailure<T>(
        code: 'INVALID_RESPONSE',
        message: 'استجابة غير متوقعة من الخادم.',
        statusCode: statusCode,
      );
    }

    final DateTime? serverTimeUtc = _parseDateTime(rawEnvelope['serverTimeUtc']);
    if (rawEnvelope['success'] == true) {
      return GatewaySuccess<T>(
        mapper(rawEnvelope['data'], serverTimeUtc),
        serverTimeUtc: serverTimeUtc,
      );
    }

    final Object? errorObj = rawEnvelope['error'];
    if (errorObj is Map<String, Object?>) {
      return GatewayFailure<T>(
        code: (errorObj['code'] as String?) ?? 'API_ERROR',
        message: (errorObj['message'] as String?) ?? 'حدث خطأ في خادم البوابة.',
        statusCode: statusCode,
      );
    }

    return GatewayFailure<T>(
      code: 'API_ERROR',
      message: 'رفض الخادم طلب البوابة.',
      statusCode: statusCode,
    );
  }

  static String _cleanBaseUrl(String raw) {
    String trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static DateTime? _parseDateTime(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
}
