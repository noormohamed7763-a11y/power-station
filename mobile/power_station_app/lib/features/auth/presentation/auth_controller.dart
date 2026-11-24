import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/network/api_client.dart';
import '../../../core/security/secure_token_storage.dart';
import '../data/auth_repository.dart';

final class AuthSessionUser {
  const AuthSessionUser({
    required this.userId,
    required this.stationId,
    required this.fullName,
    required this.phone,
    required this.role,
  });

  final int userId;
  final int stationId;
  final String fullName;
  final String phone;
  final UserRole role;
}

sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final AuthSessionUser user;
}

final class AuthError extends AuthState {
  const AuthError({
    required this.message,
    this.code,
  });

  final String message;
  final String? code;
}

final StateProvider<String> serverUrlProvider = StateProvider<String>(
  (Ref ref) => 'http://10.0.2.2:5120',
);

final Provider<TokenStorage> tokenStorageProvider = Provider<TokenStorage>(
  (Ref ref) => SecureTokenStorage(),
);

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>((Ref ref) {
  final String baseUrl = ref.watch(serverUrlProvider);
  final TokenStorage storage = ref.watch(tokenStorageProvider);
  return AuthRepository(
    apiClient: DioApiClient(baseUrl: baseUrl, tokenStorage: storage),
    tokenStorage: storage,
  );
});

final NotifierProvider<AuthController, AuthState> authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

final class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthUnauthenticated();

  Future<void> login({
    required String phone,
    required String password,
  }) async {
    state = const AuthLoading();

    final AuthRepository repository = ref.read(authRepositoryProvider);
    final AppResult<Map<String, Object?>> result = await repository.login(
      phone: phone,
      password: password,
    );

    switch (result) {
      case AppSuccess<Map<String, Object?>>(:final Map<String, Object?> data):
        final Object? rawUser = data['user'];
        if (rawUser is! Map<String, Object?>) {
          state = const AuthError(
            code: 'INVALID_RESPONSE',
            message: 'بيانات المستخدم غير مكتملة من الخادم.',
          );
          return;
        }

        final int userId = _asInt(rawUser['userId']) ?? 0;
        final int stationId = _asInt(rawUser['stationId']) ?? 0;
        final String fullName = (rawUser['fullName'] as String?) ?? '';
        final String normalizedPhone = (rawUser['phone'] as String?) ?? phone;
        final UserRole role = _parseRole(rawUser['role']);

        state = AuthAuthenticated(
          AuthSessionUser(
            userId: userId,
            stationId: stationId,
            fullName: fullName,
            phone: normalizedPhone,
            role: role,
          ),
        );

      case AppFailure<Map<String, Object?>>(:final String message, :final String code):
        state = AuthError(message: message, code: code);
    }
  }

  Future<void> logout() async {
    final AuthRepository repository = ref.read(authRepositoryProvider);
    await repository.logout();
    state = const AuthUnauthenticated();
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static UserRole _parseRole(Object? raw) {
    if (raw is int) {
      return UserRole.fromCode(raw);
    }
    if (raw is String) {
      return raw.toLowerCase() == 'admin' ? UserRole.admin : UserRole.employee;
    }
    return UserRole.employee;
  }
}
