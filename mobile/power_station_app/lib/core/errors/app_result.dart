sealed class AppResult<T> {
  const AppResult({this.serverTimeUtc});

  final DateTime? serverTimeUtc;

  bool get isSuccess => this is AppSuccess<T>;
  bool get isFailure => this is AppFailure<T>;
}

final class AppSuccess<T> extends AppResult<T> {
  const AppSuccess(this.data, {super.serverTimeUtc});

  final T data;
}

final class AppFailure<T> extends AppResult<T> {
  const AppFailure({
    required this.code,
    required this.message,
    this.statusCode,
    super.serverTimeUtc,
  });

  final String code;
  final String message;
  final int? statusCode;

  bool get isUserInactive => code == 'USER_INACTIVE';
  bool get isUnauthorized => statusCode == 401 || code == 'INVALID_CREDENTIALS';
}

final class ApiEnvelopeParser {
  const ApiEnvelopeParser._();

  static AppResult<T> parse<T>(
    Object? rawBody,
    T Function(Object? json) dataMapper, {
    int? statusCode,
  }) {
    if (rawBody is! Map<String, Object?>) {
      return AppFailure<T>(
        code: 'INVALID_RESPONSE',
        message: 'استجابة الخادم غير صالحة.',
        statusCode: statusCode,
      );
    }

    final DateTime? serverTimeUtc = _parseDateTime(rawBody['serverTimeUtc']);
    final bool success = rawBody['success'] == true;

    if (success) {
      return AppSuccess<T>(
        dataMapper(rawBody['data']),
        serverTimeUtc: serverTimeUtc,
      );
    }

    final Object? rawError = rawBody['error'];
    if (rawError is Map<String, Object?>) {
      return AppFailure<T>(
        code: (rawError['code'] as String?) ?? 'UNKNOWN_ERROR',
        message: (rawError['message'] as String?) ?? 'حدث خطأ غير متوقع.',
        statusCode: statusCode,
        serverTimeUtc: serverTimeUtc,
      );
    }

    return AppFailure<T>(
      code: 'UNKNOWN_ERROR',
      message: 'حدث خطأ غير متوقع أثناء الاتصال بالخادم.',
      statusCode: statusCode,
      serverTimeUtc: serverTimeUtc,
    );
  }

  static DateTime? _parseDateTime(Object? raw) {
    if (raw is String && raw.isNotEmpty) {
      return DateTime.tryParse(raw)?.toUtc();
    }
    return null;
  }
}
