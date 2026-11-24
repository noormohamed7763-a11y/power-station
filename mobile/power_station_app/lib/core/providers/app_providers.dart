import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../features/admin_dashboard/data/admin_repository.dart';
import '../../features/admin_sms/data/admin_sms_repository.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/collection/data/collection_repository.dart';
import '../../features/field_reading/data/field_reading_repository.dart';
import '../../features/subscriber_import/data/import_file_picker.dart';
import '../../features/subscriber_import/data/subscriber_import_repository.dart';
import '../../features/subscribers/data/subscribers_repository.dart';
import '../../sync/offline_guardrail.dart';
import '../../sync/server_anchored_clock.dart';
import '../../sync/sync_engine.dart';
import '../network/api_client.dart';
import '../printing/thermal_printer_service.dart';
import '../tariff/local_anomaly_detector.dart';
import '../tariff/local_tariff_engine.dart';

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((Ref ref) {
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  ref.onDispose(db.close);
  return db;
});

final Provider<MonotonicClock> monotonicClockProvider = Provider<MonotonicClock>(
  (Ref ref) => SystemMonotonicClock(),
);

final Provider<ServerAnchoredClock> serverAnchoredClockProvider =
    Provider<ServerAnchoredClock>(
  (Ref ref) => ServerAnchoredClock(ref.watch(monotonicClockProvider)),
);

final Provider<OfflineGuardrail> offlineGuardrailProvider = Provider<OfflineGuardrail>(
  (Ref ref) => OfflineGuardrail(ref.watch(serverAnchoredClockProvider)),
);

final Provider<LocalTariffEngine> localTariffEngineProvider = Provider<LocalTariffEngine>(
  (Ref ref) => const LocalTariffEngine(),
);

final Provider<LocalAnomalyDetector> localAnomalyDetectorProvider =
    Provider<LocalAnomalyDetector>(
  (Ref ref) => const LocalAnomalyDetector(),
);

final Provider<PowerStationApiClient> apiClientProvider = Provider<PowerStationApiClient>((Ref ref) {
  final String baseUrl = ref.watch(serverUrlProvider);
  final storage = ref.watch(tokenStorageProvider);
  return DioApiClient(baseUrl: baseUrl, tokenStorage: storage);
});

final Provider<ThermalPrinterTransport> thermalPrinterTransportProvider =
    Provider<ThermalPrinterTransport>(
  (Ref ref) => const MethodChannelBluetoothTransport(),
);

final Provider<ThermalPrinterService> thermalPrinterServiceProvider =
    Provider<ThermalPrinterService>(
  (Ref ref) => ThermalPrinterService(
    transport: ref.watch(thermalPrinterTransportProvider),
  ),
);

final Provider<AdminDataSource> adminRepositoryProvider = Provider<AdminDataSource>(
  (Ref ref) => AdminRepository(ref.watch(apiClientProvider)),
);

final Provider<AdminSmsDataSource> adminSmsRepositoryProvider =
    Provider<AdminSmsDataSource>(
  (Ref ref) => AdminSmsRepository(ref.watch(apiClientProvider)),
);

final Provider<ImportFilePicker> importFilePickerProvider = Provider<ImportFilePicker>(
  (Ref ref) => const PlatformImportFilePicker(),
);

final Provider<SubscriberImportDataSource> subscriberImportRepositoryProvider =
    Provider<SubscriberImportDataSource>(
  (Ref ref) => SubscriberImportRepository(ref.watch(apiClientProvider)),
);

final Provider<SubscribersRepository> subscribersRepositoryProvider =
    Provider<SubscribersRepository>(
  (Ref ref) => SubscribersRepository(
    ref.watch(appDatabaseProvider),
    apiClient: ref.watch(apiClientProvider),
  ),
);

final Provider<FieldReadingRepository> fieldReadingRepositoryProvider =
    Provider<FieldReadingRepository>(
  (Ref ref) => FieldReadingRepository(
    database: ref.watch(appDatabaseProvider),
    tariffEngine: ref.watch(localTariffEngineProvider),
  ),
);

final Provider<CollectionRepository> collectionRepositoryProvider =
    Provider<CollectionRepository>(
  (Ref ref) => CollectionRepository(
    database: ref.watch(appDatabaseProvider),
    guardrail: ref.watch(offlineGuardrailProvider),
  ),
);

final Provider<SyncEngine> syncEngineProvider = Provider<SyncEngine>(
  (Ref ref) => SyncEngine(
    database: ref.watch(appDatabaseProvider),
    apiClient: ref.watch(apiClientProvider),
    monotonicClock: ref.watch(monotonicClockProvider),
  ),
);

/// Optional 4-digit PIN quick-lock toggle (disabled by default per AGENTS.md Section 5.3).
final StateProvider<bool> quickPinLockEnabledProvider = StateProvider<bool>(
  (Ref ref) => false,
);

/// Live sync banner refresh counter incremented whenever local queues or sync state change.
final StateProvider<int> syncStateVersionProvider = StateProvider<int>(
  (Ref ref) => 0,
);
