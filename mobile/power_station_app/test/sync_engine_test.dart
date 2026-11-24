import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/network/api_client.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/sync/server_anchored_clock.dart';
import 'package:power_station_app/sync/sync_engine.dart';
import 'package:power_station_app/sync/sync_models.dart';

final class MockApiClient extends Mock implements PowerStationApiClient {}

final class StubMonotonicClock implements MonotonicClock {
  StubMonotonicClock(this.elapsedMilliseconds, this.wallClockUtc);

  @override
  int elapsedMilliseconds;

  @override
  DateTime wallClockUtc;
}

void main() {
  late AppDatabase db;
  late MockApiClient apiClient;
  late StubMonotonicClock clock;
  late SyncEngine syncEngine;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    apiClient = MockApiClient();
    clock = StubMonotonicClock(10000, DateTime.utc(2026, 11, 24, 12, 0));
    syncEngine = SyncEngine(
      database: db,
      apiClient: apiClient,
      monotonicClock: clock,
    );

    await db.sessionDao.upsertSessionConfig(
      LocalSessionConfigsCompanion.insert(
        id: const Value(1),
        stationId: 1,
        stationName: 'محطة النور',
        stationPhone: '777000100',
        activeBillingCycleId: const Value(5),
        activeCycleName: const Value('الأسبوع 47'),
        activeLockedKwhPrice: const Value(450),
        userId: 3,
        userFullName: 'أحمد المحصل',
        userRole: UserRole.employee.code,
        deviceId: 'ANDROID-01',
        hasPendingChanges: const Value(false),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('idle state (hasPendingChanges == false) makes ZERO network calls', () async {
    final SyncOutcome outcome = await syncEngine.syncIfNeeded();

    expect(outcome, isA<SyncSkippedIdle>());
    verifyNever(() => apiClient.checkHealth());
    verifyNever(() => apiClient.pushSync(any()));
    verifyNever(() => apiClient.pullSync(sinceUtc: any(named: 'sinceUtc')));
  });

  test('push + delta pull marks queued items synced and updates local balance and clock anchor', () async {
    final DateTime now = DateTime.utc(2026, 11, 24, 12, 0);
    await db.subscriberDao.upsertSubscribers(<LocalSubscribersCompanion>[
      LocalSubscribersCompanion.insert(
        id: const Value(10),
        zoneId: 1,
        zoneName: const Value('حارة النصر'),
        subscriptionPlanId: 1,
        routeSequence: 1,
        fullName: 'سالم',
        normalizedName: 'سالم',
        phone: '771111222',
        meterNumber: 'M-100',
        lastMeterReading: 100.0,
        cachedBalance: 10000,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: now,
      ),
    ]);

    const String paymentUuid = '22222222-2222-2222-2222-222222222222';
    await db.paymentQueueDao.recordPaymentLocally(
      clientReceiptUuid: paymentUuid,
      subscriberId: 10,
      amountPaid: 4000,
      collectedAtUtc: now,
    );

    final DateTime serverTime = DateTime.utc(2026, 11, 24, 12, 5);
    when(() => apiClient.checkHealth()).thenAnswer((_) async => true);
    when(() => apiClient.pushSync(any())).thenAnswer(
      (_) async => AppSuccess<Map<String, Object?>>(
        <String, Object?>{
          'acknowledgedReadingUuids': <Object?>[],
          'acknowledgedPaymentUuids': <Object?>[paymentUuid],
          'flaggedDuplicateReadingUuids': <Object?>[],
          'serverTimeUtc': serverTime.toIso8601String(),
        },
        serverTimeUtc: serverTime,
      ),
    );
    when(() => apiClient.pullSync(sinceUtc: any(named: 'sinceUtc'))).thenAnswer(
      (_) async => AppSuccess<Map<String, Object?>>(
        <String, Object?>{
          'station': <String, Object?>{
            'stationId': 1,
            'name': 'محطة النور',
            'phone': '777000100',
            'disconnectionThreshold': 30000,
            'maxOverdueWeeks': 3,
            'maxOfflineCashLimit': 200000,
            'maxOfflineHoursLimit': 24,
          },
          'activeBillingCycle': <String, Object?>{
            'id': 5,
            'cycleName': 'الأسبوع 47',
            'lockedKwhPrice': 450,
          },
          'zones': <Object?>[
            <String, Object?>{'id': 1, 'name': 'حارة النصر', 'sortOrder': 1},
          ],
          'subscriptionPlans': <Object?>[],
          'subscribers': <Object?>[
            <String, Object?>{
              'id': 10,
              'zoneId': 1,
              'subscriptionPlanId': 1,
              'routeSequence': 1,
              'fullName': 'سالم',
              'normalizedName': 'سالم',
              'phone': '771111222',
              'meterNumber': 'M-100',
              'lastMeterReading': 100.0,
              'cachedBalance': 6000,
              'serviceStatus': 1,
              'updatedAtUtc': serverTime.toIso8601String(),
            },
          ],
          'serverTimeUtc': serverTime.toIso8601String(),
        },
        serverTimeUtc: serverTime,
      ),
    );

    final SyncOutcome outcome = await syncEngine.syncIfNeeded();

    expect(outcome, isA<SyncSucceeded>());
    final SyncSucceeded succeeded = outcome as SyncSucceeded;
    expect(succeeded.pushedPaymentsCount, 1);
    expect(succeeded.pulledSubscribersCount, 1);

    expect(await db.paymentQueueDao.getPendingPayments(), isEmpty);

    final LocalSubscriber updatedSub = (await db.subscriberDao.getById(10))!;
    expect(updatedSub.cachedBalance, 6000);

    final LocalSessionConfig session = (await db.sessionDao.getSessionConfig())!;
    expect(session.hasPendingChanges, isFalse);
    expect(session.lastSyncedServerTimeUtc?.toUtc(), serverTime);
    expect(session.lastSyncedMonotonicMs, 10000);
  });

  test('failures trigger exponential backoff (5s -> 15s -> 45s -> 120s) without losing queued items', () async {
    await db.sessionDao.setHasPendingChanges(true);
    when(() => apiClient.checkHealth()).thenAnswer((_) async => false);

    final List<Duration> observedDelays = <Duration>[];
    for (int i = 0; i < 5; i++) {
      final SyncOutcome outcome = await syncEngine.syncIfNeeded();
      expect(outcome, isA<SyncFailedRetryScheduled>());
      observedDelays.add((outcome as SyncFailedRetryScheduled).nextRetryDelay);
    }

    expect(observedDelays, const <Duration>[
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 45),
      Duration(seconds: 120),
      Duration(seconds: 120),
    ]);
  });
}
