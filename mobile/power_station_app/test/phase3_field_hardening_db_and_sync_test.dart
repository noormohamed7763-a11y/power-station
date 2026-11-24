import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';
import 'package:power_station_app/core/network/api_client.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/database/daos/subscriber_dao.dart';
import 'package:power_station_app/features/field_reading/data/field_reading_repository.dart';
import 'package:power_station_app/features/subscribers/data/subscribers_repository.dart';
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
  late MockApiClient mockApi;
  late StubMonotonicClock clock;
  late SubscribersRepository subscribersRepo;
  late FieldReadingRepository fieldReadingRepo;
  late SyncEngine syncEngine;

  final DateTime baseTime = DateTime.utc(2026, 11, 24, 12, 0);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    mockApi = MockApiClient();
    clock = StubMonotonicClock(25000, baseTime);
    subscribersRepo = SubscribersRepository(db, apiClient: mockApi);
    fieldReadingRepo = FieldReadingRepository(database: db);
    syncEngine = SyncEngine(
      database: db,
      apiClient: mockApi,
      monotonicClock: clock,
    );

    await db.sessionDao.upsertSessionConfig(
      LocalSessionConfigsCompanion.insert(
        id: const Value(1),
        stationId: 1,
        stationName: 'محطة النور',
        stationPhone: '777000100',
        activeBillingCycleId: const Value(5),
        activeCycleName: const Value('الأسبوع 48'),
        activeLockedKwhPrice: const Value(450),
        userId: 3,
        userFullName: 'أحمد المحصل',
        userRole: UserRole.employee.code,
        deviceId: 'ANDROID-P3',
        lastPulledAtUtc: Value(baseTime.subtract(const Duration(minutes: 30))),
        hasPendingChanges: const Value(false),
      ),
    );

    await db.sessionDao.upsertSubscriptionPlans(<LocalSubscriptionPlansCompanion>[
      LocalSubscriptionPlansCompanion.insert(
        id: const Value(1),
        name: 'التعرفة الموحدة',
        planType: SubscriptionPlanType.standardUnifiedKwh.code,
        weeklyFixedFee: const Value(500),
        minimumCharge: const Value(1500),
        isDefault: const Value(true),
      ),
    ]);

    await db.subscriberDao.upsertSubscribers(<LocalSubscribersCompanion>[
      LocalSubscribersCompanion.insert(
        id: const Value(10),
        zoneId: 1,
        zoneName: const Value('حارة النصر'),
        subscriptionPlanId: 1,
        routeSequence: 1,
        fullName: 'عبدالله التاجر - منزل',
        normalizedName: 'عبدالله التاجر - منزل'.normalizeArabic(),
        phone: '779999999',
        previousPhone: const Value('771111222'),
        phoneUpdatedAtUtc: Value(baseTime.subtract(const Duration(hours: 2))),
        meterNumber: 'M-9999',
        lastMeterReading: 9980.0,
        cachedBalance: 0,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: baseTime,
      ),
      LocalSubscribersCompanion.insert(
        id: const Value(11),
        zoneId: 1,
        zoneName: const Value('حارة النصر'),
        subscriptionPlanId: 1,
        routeSequence: 2,
        fullName: 'عبدالله التاجر - محل',
        normalizedName: 'عبدالله التاجر - محل'.normalizeArabic(),
        phone: '777555666',
        meterNumber: 'M-SHOP',
        lastMeterReading: 120.0,
        cachedBalance: 5000,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: baseTime,
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  test('searching by previousPhone finds subscriber in < 50ms and flags matchedByPreviousPhone', () async {
    final Stopwatch sw = Stopwatch()..start();
    final List<SubscriberSearchMatch> byOldPhone =
        await subscribersRepo.searchWithMatches('٠٧٧١١١١٢٢٢');
    sw.stop();

    expect(sw.elapsedMilliseconds, lessThan(50));
    expect(byOldPhone, hasLength(1));
    expect(byOldPhone.first.subscriber.id, 10);
    expect(byOldPhone.first.matchedByPreviousPhone, isTrue);

    final List<SubscriberSearchMatch> byCurrentPhone =
        await subscribersRepo.searchWithMatches('779999999');
    expect(byCurrentPhone, hasLength(1));
    expect(byCurrentPhone.first.subscriber.id, 10);
    expect(byCurrentPhone.first.matchedByPreviousPhone, isFalse);
  });

  test('offline multi-meter phone overlap detection returns existing meter owner cleanly', () async {
    final overlaps = await subscribersRepo.findSubscribersByPhone(
      '0777555666',
      excludeSubscriberId: 10,
    );

    expect(overlaps, hasLength(1));
    expect(overlaps.first.id, 11);
    expect(overlaps.first.meterNumber, 'M-SHOP');
  });

  test('offline meter rollover (9999 -> 0000) resets baseline so subsequent reading 45 bills exact 45 kWh', () async {
    final LocalSubscriber afterRollover = await fieldReadingRepo.replaceMeterOffline(
      subscriberId: 10,
      replacementType: MeterReplacementType.rollover9999To0000,
      oldMeterFinalReading: 9980.0,
      newMeterInitialReading: 0.0,
      reason: 'اكتمال دورة العداد 9999 إلى 0000',
      replacedAtUtc: baseTime,
    );

    expect(afterRollover.meterNumber, 'M-9999');
    expect(afterRollover.lastMeterReading, 0.0);

    final LocalReadingsQueueData reading = await fieldReadingRepo.submitReadingOffline(
      subscriberId: 10,
      currentReading: 45.0,
      readingStatus: ReadingStatus.normal,
      readAtUtc: baseTime.add(const Duration(minutes: 1)),
    );

    expect(reading.previousReading, 0.0);
    expect(reading.currentReading, 45.0);
    expect(reading.consumption, 45.0);
    // Exact YER: (45 * 450) + 500 = 20,750 YER
    expect(reading.estimatedAmount, 20750);

    final LocalSubscriber updatedSub = (await db.subscriberDao.getById(10))!;
    expect(updatedSub.lastMeterReading, 45.0);
    expect(updatedSub.cachedBalance, 20750);
  });

  test('SyncEngine pushes phoneUpdates + meterReplacements + readings and handles stale LWW phone updates on pull', () async {
    // 1. Queue an offline phone update (which server will report as stale LWW),
    //    a meter rollover, and a reading of 45 kWh.
    await subscribersRepo.updatePhoneOffline(
      subscriberId: 10,
      newPhone: '770123456',
      reason: 'تعديل قديم بدون إنترنت',
      changedAtUtc: baseTime.subtract(const Duration(hours: 3)),
    );
    await fieldReadingRepo.replaceMeterOffline(
      subscriberId: 10,
      replacementType: MeterReplacementType.rollover9999To0000,
      oldMeterFinalReading: 9980.0,
      newMeterInitialReading: 0.0,
      reason: 'دوران العداد',
      replacedAtUtc: baseTime.subtract(const Duration(minutes: 5)),
    );
    await fieldReadingRepo.submitReadingOffline(
      subscriberId: 10,
      currentReading: 45.0,
      readingStatus: ReadingStatus.normal,
      readAtUtc: baseTime.subtract(const Duration(minutes: 4)),
    );

    final pendingPhone = (await db.fieldHardeningDao.getPendingPhoneUpdates()).single;
    final pendingReplacement = (await db.fieldHardeningDao.getPendingMeterReplacements()).single;
    final pendingReading = (await db.readingQueueDao.getPendingReadings()).single;

    final DateTime serverTime = baseTime.add(const Duration(minutes: 5));
    Map<String, Object?>? capturedPushPayload;

    when(() => mockApi.checkHealth()).thenAnswer((_) async => true);
    when(() => mockApi.pushSync(any())).thenAnswer((Invocation inv) async {
      capturedPushPayload = inv.positionalArguments.first as Map<String, Object?>;
      return AppSuccess<Map<String, Object?>>(
        <String, Object?>{
          'acknowledgedReadingUuids': <Object?>[pendingReading.clientUuid],
          'acknowledgedPaymentUuids': <Object?>[],
          'flaggedDuplicateReadingUuids': <Object?>[],
          'acknowledgedPhoneUpdateUuids': <Object?>[pendingPhone.clientUuid],
          'stalePhoneUpdateUuids': <Object?>[pendingPhone.clientUuid],
          'acknowledgedMeterReplacementUuids': <Object?>[pendingReplacement.clientUuid],
          'flaggedAnomalyReadingUuids': <Object?>[],
          'serverTimeUtc': serverTime.toIso8601String(),
        },
        serverTimeUtc: serverTime,
      );
    });

    // Because stalePhoneUpdateUuids is non-empty, SyncEngine requests full pull (sinceUtc: null)
    // and restores the authoritative newer server phone ('778888888').
    when(() => mockApi.pullSync(sinceUtc: null)).thenAnswer(
      (_) async => AppSuccess<Map<String, Object?>>(
        <String, Object?>{
          'station': <String, Object?>{
            'stationId': 1,
            'name': 'محطة النور',
            'phone': '777000100',
            'disconnectionThreshold': 30000,
            'maxOverdueWeeks': 3,
          },
          'activeBillingCycle': <String, Object?>{
            'id': 5,
            'cycleName': 'الأسبوع 48',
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
              'fullName': 'عبدالله التاجر - منزل',
              'normalizedName': 'عبدالله التاجر - منزل'.normalizeArabic(),
              'phone': '778888888',
              'previousPhone': '779999999',
              'phoneUpdatedAtUtc': baseTime.toIso8601String(),
              'meterNumber': 'M-9999',
              'lastMeterReading': 45.0,
              'cachedBalance': 20750,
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
    expect(succeeded.pushedPhoneUpdatesCount, 1);
    expect(succeeded.stalePhoneUpdatesCount, 1);
    expect(succeeded.pushedMeterReplacementsCount, 1);
    expect(succeeded.pushedReadingsCount, 1);

    expect(capturedPushPayload!['phoneUpdates'], isA<List<Object?>>());
    expect(capturedPushPayload!['meterReplacements'], isA<List<Object?>>());

    expect(await db.fieldHardeningDao.getPendingPhoneUpdates(), isEmpty);
    expect(await db.fieldHardeningDao.getPendingMeterReplacements(), isEmpty);
    expect(await db.readingQueueDao.getPendingReadings(), isEmpty);

    final LocalSubscriber syncedSub = (await db.subscriberDao.getById(10))!;
    expect(syncedSub.phone, '778888888');
    expect(syncedSub.previousPhone, '779999999');

    final LocalSessionConfig session = (await db.sessionDao.getSessionConfig())!;
    expect(session.hasPendingChanges, isFalse);
  });
}
