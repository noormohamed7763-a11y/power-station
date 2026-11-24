import '../../../core/errors/app_result.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/network/api_client.dart';
import '../../../core/security/secure_token_storage.dart';

final class AuthRepository {
  const AuthRepository({
    required PowerStationApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final PowerStationApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<AppResult<Map<String, Object?>>> login({
    required String phone,
    required String password,
  }) =>
      _apiClient.login(phone: phone.toYemeniPhone(), password: password);

  Future<void> logout() => _tokenStorage.clearTokens();
}
