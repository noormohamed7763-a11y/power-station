import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum SimSelectionMode {
  dualSimRoundRobin('dual_rr', 'توزيع تلقائي على الشريحتين'),
  sim1Only('sim1', 'الشريحة 1'),
  sim2Only('sim2', 'الشريحة 2');

  const SimSelectionMode(this.storageKey, this.arabicLabel);

  final String storageKey;
  final String arabicLabel;

  static SimSelectionMode fromKey(String? key) => switch (key) {
        'sim1' => SimSelectionMode.sim1Only,
        'sim2' => SimSelectionMode.sim2Only,
        _ => SimSelectionMode.dualSimRoundRobin,
      };
}

final class GatewayConfig {
  const GatewayConfig({
    this.serverUrl = 'http://10.0.2.2:5000',
    this.gatewayApiKey = '',
    this.simSelectionMode = SimSelectionMode.dualSimRoundRobin,
    this.minDelaySeconds = 15,
    this.maxDelaySeconds = 25,
    this.idlePollSeconds = 20,
  });

  final String serverUrl;
  final String gatewayApiKey;
  final SimSelectionMode simSelectionMode;
  final int minDelaySeconds;
  final int maxDelaySeconds;
  final int idlePollSeconds;

  bool get isConfigured =>
      serverUrl.trim().isNotEmpty && gatewayApiKey.trim().isNotEmpty;

  GatewayConfig copyWith({
    String? serverUrl,
    String? gatewayApiKey,
    SimSelectionMode? simSelectionMode,
    int? minDelaySeconds,
    int? maxDelaySeconds,
    int? idlePollSeconds,
  }) =>
      GatewayConfig(
        serverUrl: serverUrl ?? this.serverUrl,
        gatewayApiKey: gatewayApiKey ?? this.gatewayApiKey,
        simSelectionMode: simSelectionMode ?? this.simSelectionMode,
        minDelaySeconds: minDelaySeconds ?? this.minDelaySeconds,
        maxDelaySeconds: maxDelaySeconds ?? this.maxDelaySeconds,
        idlePollSeconds: idlePollSeconds ?? this.idlePollSeconds,
      );
}

abstract interface class GatewayConfigStorage {
  Future<GatewayConfig> readConfig();

  Future<void> saveConfig(GatewayConfig config);
}

final class SecureGatewayConfigStorage implements GatewayConfigStorage {
  const SecureGatewayConfigStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _keyServerUrl = 'gw_server_url';
  static const String _keyApiKey = 'gw_api_key';
  static const String _keySimMode = 'gw_sim_mode';
  static const String _keyMinDelay = 'gw_min_delay';
  static const String _keyMaxDelay = 'gw_max_delay';

  final FlutterSecureStorage _storage;

  @override
  Future<GatewayConfig> readConfig() async {
    final String? url = await _storage.read(key: _keyServerUrl);
    final String? apiKey = await _storage.read(key: _keyApiKey);
    final String? simMode = await _storage.read(key: _keySimMode);
    final String? minRaw = await _storage.read(key: _keyMinDelay);
    final String? maxRaw = await _storage.read(key: _keyMaxDelay);

    final int minS = (int.tryParse(minRaw ?? '') ?? 15).clamp(15, 25);
    final int maxS = (int.tryParse(maxRaw ?? '') ?? 25).clamp(minS, 25);

    return GatewayConfig(
      serverUrl: url ?? 'http://10.0.2.2:5000',
      gatewayApiKey: apiKey ?? '',
      simSelectionMode: SimSelectionMode.fromKey(simMode),
      minDelaySeconds: minS,
      maxDelaySeconds: maxS,
    );
  }

  @override
  Future<void> saveConfig(GatewayConfig config) async {
    await _storage.write(key: _keyServerUrl, value: config.serverUrl.trim());
    await _storage.write(key: _keyApiKey, value: config.gatewayApiKey.trim());
    await _storage.write(key: _keySimMode, value: config.simSelectionMode.storageKey);
    await _storage.write(key: _keyMinDelay, value: config.minDelaySeconds.toString());
    await _storage.write(key: _keyMaxDelay, value: config.maxDelaySeconds.toString());
  }
}
