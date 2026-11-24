import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../errors/app_result.dart';
import '../security/secure_token_storage.dart';

abstract interface class PowerStationApiClient {
  Future<bool> checkHealth();

  Future<AppResult<Map<String, Object?>>> login({
    required String phone,
    required String password,
  });

  Future<AppResult<Map<String, Object?>>> refreshToken({
    required String refreshToken,
  });

  Future<AppResult<Map<String, Object?>>> pushSync(Map<String, Object?> payload);

  Future<AppResult<Map<String, Object?>>> pullSync({DateTime? sinceUtc});

  Future<AppResult<Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
  });

  Future<AppResult<Object?>> postJson(
    String path, {
    Map<String, Object?>? body,
  });

  Future<AppResult<Object?>> putJson(
    String path, {
    required Map<String, Object?> body,
  });

  Future<AppResult<Object?>> patchJson(
    String path, {
    required Map<String, Object?> body,
  });

  Future<AppResult<Object?>> postMultipart(
    String path, {
    required String fileField,
    required String fileName,
    required Uint8List fileBytes,
    Map<String, Object?>? queryParameters,
  });

  Future<AppResult<Uint8List>> getBytes(
    String path, {
    Map<String, Object?>? queryParameters,
  });
}

final class DioApiClient implements PowerStationApiClient {
  DioApiClient({
    required String baseUrl,
    required TokenStorage tokenStorage,
    Dio? dio,
    void Function()? onAccountDeactivated,
  })  : _tokenStorage = tokenStorage,
        _onAccountDeactivated = onAccountDeactivated,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl,
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 25),
                headers: const <String, Object?>{
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final void Function()? _onAccountDeactivated;

  @override
  Future<bool> checkHealth() async {
    try {
      final Response<Object?> response = await _dio.get<Object?>('/api/v1/health');
      return response.statusCode == 200;
    } on DioException {
      return false;
    }
  }

  @override
  Future<AppResult<Map<String, Object?>>> login({
    required String phone,
    required String password,
  }) async {
    final result = await _executeUnauthenticated(
      () => _dio.post<Object?>(
        '/api/v1/auth/login',
        data: <String, Object?>{'phone': phone, 'password': password},
      ),
    );

    if (result is AppSuccess<Map<String, Object?>>) {
      final String? access = result.data['accessToken'] as String?;
      final String? refresh = result.data['refreshToken'] as String?;
      if (access != null && refresh != null) {
        await _tokenStorage.saveTokens(accessToken: access, refreshToken: refresh);
      }
    }

    return result;
  }

  @override
  Future<AppResult<Map<String, Object?>>> refreshToken({
    required String refreshToken,
  }) async {
    final result = await _executeUnauthenticated(
      () => _dio.post<Object?>(
        '/api/v1/auth/refresh',
        data: <String, Object?>{'refreshToken': refreshToken},
      ),
    );

    if (result is AppSuccess<Map<String, Object?>>) {
      final String? access = result.data['accessToken'] as String?;
      final String? refresh = result.data['refreshToken'] as String?;
      if (access != null && refresh != null) {
        await _tokenStorage.saveTokens(accessToken: access, refreshToken: refresh);
      }
    } else if (result is AppFailure<Map<String, Object?>> && result.isUserInactive) {
      await _tokenStorage.clearTokens();
      _onAccountDeactivated?.call();
    }

    return result;
  }

  @override
  Future<AppResult<Map<String, Object?>>> pushSync(Map<String, Object?> payload) =>
      _executeAuthenticated(
        (String token) => _dio.post<Object?>(
          '/api/v1/sync/push',
          data: payload,
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Map<String, Object?>>> pullSync({DateTime? sinceUtc}) =>
      _executeAuthenticated(
        (String token) => _dio.get<Object?>(
          '/api/v1/sync/pull',
          queryParameters: sinceUtc == null
              ? null
              : <String, Object?>{'sinceUtc': sinceUtc.toUtc().toIso8601String()},
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
  }) =>
      _executeAuthenticatedRaw(
        (String token) => _dio.get<Object?>(
          path,
          queryParameters: queryParameters,
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Object?>> postJson(
    String path, {
    Map<String, Object?>? body,
  }) =>
      _executeAuthenticatedRaw(
        (String token) => _dio.post<Object?>(
          path,
          data: body,
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Object?>> putJson(
    String path, {
    required Map<String, Object?> body,
  }) =>
      _executeAuthenticatedRaw(
        (String token) => _dio.put<Object?>(
          path,
          data: body,
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Object?>> patchJson(
    String path, {
    required Map<String, Object?> body,
  }) =>
      _executeAuthenticatedRaw(
        (String token) => _dio.patch<Object?>(
          path,
          data: body,
          options: Options(headers: <String, Object?>{'Authorization': 'Bearer $token'}),
        ),
      );

  @override
  Future<AppResult<Object?>> postMultipart(
    String path, {
    required String fileField,
    required String fileName,
    required Uint8List fileBytes,
    Map<String, Object?>? queryParameters,
  }) =>
      _executeAuthenticatedRaw((String token) {
        final FormData formData = FormData.fromMap(<String, Object?>{
          fileField: MultipartFile.fromBytes(fileBytes, filename: fileName),
        });

        return _dio.post<Object?>(
          path,
          data: formData,
          queryParameters: queryParameters,
          options: Options(
            contentType: 'multipart/form-data',
            headers: <String, Object?>{
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          ),
        );
      });

  @override
  Future<AppResult<Uint8List>> getBytes(
    String path, {
    Map<String, Object?>? queryParameters,
  }) async {
    final StoredTokens? tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      return const AppFailure<Uint8List>(
        code: 'INVALID_CREDENTIALS',
        message: 'يرجى تسجيل الدخول للمتابعة.',
        statusCode: 401,
      );
    }

    Future<AppResult<Uint8List>> runOnce(String token) async {
      try {
        final Response<List<int>> response = await _dio.get<List<int>>(
          path,
          queryParameters: queryParameters,
          options: Options(
            responseType: ResponseType.bytes,
            headers: <String, Object?>{'Authorization': 'Bearer $token'},
          ),
        );
        final List<int> rawBytes = response.data ?? const <int>[];
        return AppSuccess<Uint8List>(Uint8List.fromList(rawBytes));
      } on DioException catch (ex) {
        return AppFailure<Uint8List>(
          code: 'NETWORK_ERROR',
          message: 'تعذر تنزيل الملف من الخادم.',
          statusCode: ex.response?.statusCode,
        );
      }
    }

    final AppResult<Uint8List> first = await runOnce(tokens.accessToken);
    if (first is AppFailure<Uint8List> && first.statusCode == 401) {
      final refreshed = await refreshToken(refreshToken: tokens.refreshToken);
      if (refreshed is AppSuccess<Map<String, Object?>>) {
        final StoredTokens? newTokens = await _tokenStorage.readTokens();
        if (newTokens != null) {
          return runOnce(newTokens.accessToken);
        }
      } else if (refreshed is AppFailure<Map<String, Object?>>) {
        return AppFailure<Uint8List>(
          code: refreshed.code,
          message: refreshed.message,
          statusCode: refreshed.statusCode,
        );
      }
    }

    return first;
  }

  Future<AppResult<Object?>> _executeAuthenticatedRaw(
    Future<Response<Object?>> Function(String accessToken) request,
  ) async {
    final StoredTokens? tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      return const AppFailure<Object?>(
        code: 'INVALID_CREDENTIALS',
        message: 'يرجى تسجيل الدخول للمتابعة.',
        statusCode: 401,
      );
    }

    Future<AppResult<Object?>> runOnce(String token) async {
      try {
        final Response<Object?> response = await request(token);
        return ApiEnvelopeParser.parse<Object?>(
          response.data,
          (Object? raw) => raw,
          statusCode: response.statusCode,
        );
      } on DioException catch (ex) {
        final Response<Object?>? errResp = ex.response;
        if (errResp != null && errResp.data is Map<String, Object?>) {
          return ApiEnvelopeParser.parse<Object?>(
            errResp.data,
            (Object? raw) => raw,
            statusCode: errResp.statusCode,
          );
        }
        return AppFailure<Object?>(
          code: 'NETWORK_ERROR',
          message: 'تعذر الاتصال بالخادم. يرجى التحقق من توفر الإنترنت.',
          statusCode: errResp?.statusCode,
        );
      }
    }

    final AppResult<Object?> first = await runOnce(tokens.accessToken);
    if (first is AppFailure<Object?> && first.statusCode == 401) {
      final refreshed = await refreshToken(refreshToken: tokens.refreshToken);
      if (refreshed is AppSuccess<Map<String, Object?>>) {
        final StoredTokens? newTokens = await _tokenStorage.readTokens();
        if (newTokens != null) {
          return runOnce(newTokens.accessToken);
        }
      } else if (refreshed is AppFailure<Map<String, Object?>>) {
        return AppFailure<Object?>(
          code: refreshed.code,
          message: refreshed.message,
          statusCode: refreshed.statusCode,
        );
      }
    }

    if (first is AppFailure<Object?> && first.isUserInactive) {
      await _tokenStorage.clearTokens();
      _onAccountDeactivated?.call();
    }

    return first;
  }

  Future<AppResult<Map<String, Object?>>> _executeAuthenticated(
    Future<Response<Object?>> Function(String accessToken) request,
  ) async {
    final StoredTokens? tokens = await _tokenStorage.readTokens();
    if (tokens == null) {
      return const AppFailure<Map<String, Object?>>(
        code: 'INVALID_CREDENTIALS',
        message: 'يرجى تسجيل الدخول للمتابعة.',
        statusCode: 401,
      );
    }

    final firstAttempt = await _executeUnauthenticated(() => request(tokens.accessToken));
    if (firstAttempt is AppFailure<Map<String, Object?>> && firstAttempt.statusCode == 401) {
      final refreshed = await refreshToken(refreshToken: tokens.refreshToken);
      if (refreshed is AppSuccess<Map<String, Object?>>) {
        final StoredTokens? newTokens = await _tokenStorage.readTokens();
        if (newTokens != null) {
          return _executeUnauthenticated(() => request(newTokens.accessToken));
        }
      } else if (refreshed is AppFailure<Map<String, Object?>>) {
        return refreshed;
      }
    }

    if (firstAttempt is AppFailure<Map<String, Object?>> && firstAttempt.isUserInactive) {
      await _tokenStorage.clearTokens();
      _onAccountDeactivated?.call();
    }

    return firstAttempt;
  }

  Future<AppResult<Map<String, Object?>>> _executeUnauthenticated(
    Future<Response<Object?>> Function() request,
  ) async {
    try {
      final Response<Object?> response = await request();
      return ApiEnvelopeParser.parse<Map<String, Object?>>(
        response.data,
        _asJsonMap,
        statusCode: response.statusCode,
      );
    } on DioException catch (ex) {
      final Response<Object?>? errResp = ex.response;
      if (errResp != null && errResp.data is Map<String, Object?>) {
        return ApiEnvelopeParser.parse<Map<String, Object?>>(
          errResp.data,
          _asJsonMap,
          statusCode: errResp.statusCode,
        );
      }

      return AppFailure<Map<String, Object?>>(
        code: 'NETWORK_ERROR',
        message: 'تعذر الاتصال بالخادم. يرجى التحقق من توفر الإنترنت.',
        statusCode: errResp?.statusCode,
      );
    }
  }

  static Map<String, Object?> _asJsonMap(Object? raw) {
    if (raw is Map<String, Object?>) {
      return raw;
    }
    return const <String, Object?>{};
  }
}
