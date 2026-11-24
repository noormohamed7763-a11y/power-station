import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';
import 'package:power_station_app/core/utils/receipt_code_generator.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/features/field_reading/data/field_reading_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());

    await db.sessionDao.upsertSessionConfig(
      LocalSessionConfigsCompanion.insert(
        id: const Value(1),
        stationId: 1,
        stationName: 'محطة النور',
        stationPhone: '777000100',
        activeBillingCycleId: const Value(5),
        activeCycleName: const Value('الأسبوع 47'),
        activeLockedKwhPrice: const Value(437),
        userId: 3,
        userFullName: 'أحمد المحصل',
        userRole: UserRole.employee.code,
        deviceId: 'ANDROID-DEV-01',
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
  });

  tearDown(() async {
    await db.close();
  });

  test('sub-50ms search benchmark across 2,000 Yemeni subscribers with unnormalized query', () async {
    final DateTime now = DateTime.utc(2026, 11, 24, 10, 0);
    final List<LocalSubscribersCompanion> batch = List<LocalSubscribersCompanion>.generate(
      2000,
      (int i) {
        final int id = i + 1;
        final String fullName = id == 1750 ? 'أحمد إبراهيم الأهدل' : 'مشترك رقم $id الحارة';
        final String phone = id == 1750 ? '771998877' : '770${(100000 + id).toString()}';
        return LocalSubscribersCompanion.insert(
          id: Value(id),
          zoneId: (i % 10) + 1,
          zoneName: Value('حارة ${(i % 10) + 1}'),
          subscriptionPlanId: 1,
          routeSequence: i,
          fullName: fullName,
          normalizedName: fullName.normalizeArabic(),
          phone: phone,
          meterNumber: 'M-${10000 + id}',
          lastMeterReading: 100.0,
          cachedBalance: 0,
          serviceStatus: ServiceStatus.active.code,
          updatedAtUtc: now,
        );
      },
      growable: false,
    );

    await db.subscriberDao.upsertSubscribers(batch);

    // Search by unnormalized hamza & diacritics
    final Stopwatch nameWatch = Stopwatch()..start();
    final List<LocalSubscriber> byName = await db.subscriberDao.search('أَحْمَدُ إِبْرَاهِيمُ');
    nameWatch.stop();

    expect(byName, hasLength(1));
    expect(byName.first.id, 1750);
    expect(nameWatch.elapsedMilliseconds, lessThan(50));

    // Search by Eastern Arabic digits phone with +967 prefix
    final Stopwatch phoneWatch = Stopwatch()..start();
    final List<LocalSubscriber> byPhone = await db.subscriberDao.search('+٩٦٧ ٧٧١٩٩٨٨٧٧');
    phoneWatch.stop();

    expect(byPhone, hasLength(1));
    expect(byPhone.first.id, 1750);
    expect(phoneWatch.elapsedMilliseconds, lessThan(50));
  });

  test('Write-Ahead atomic reading + street collection updates balance, receipt code, and printCount', () async {
    final DateTime now = DateTime.utc(2026, 11, 24, 11, 0);
    await db.subscriberDao.upsertSubscribers(<LocalSubscribersCompanion>[
      LocalSubscribersCompanion.insert(
        id: const Value(10),
        zoneId: 1,
        zoneName: const Value('حارة النصر'),
        subscriptionPlanId: 1,
        routeSequence: 1,
        fullName: 'سالم علي',
        normalizedName: 'سالم علي'.normalizeArabic(),
        phone: '771111222',
        meterNumber: 'M-100',
        lastMeterReading: 100.0,
        cachedBalance: 0,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: now,
      ),
    ]);

    // 1. Offline reading: 100 -> 131.1 kWh = 14,091 exact YER
    final readingRepo = FieldReadingRepository(database: db);
    final reading = await readingRepo.submitReadingOffline(
      subscriberId: 10,
      currentReading: 131.1,
      readingStatus: ReadingStatus.normal,
      readAtUtc: now,
    );

    expect(reading.estimatedAmount, 14091);

    LocalSubscriber sub = (await db.subscriberDao.getById(10))!;
    expect(sub.lastMeterReading, 131.1);
    expect(sub.cachedBalance, 14091);

    // 2. Instant street partial payment: 5,000 YER -> remaining 9,091 YER
    final payment = await db.paymentQueueDao.recordPaymentLocally(
      clientReceiptUuid: '11111111-1111-1111-1111-111111111111',
      subscriberId: 10,
      amountPaid: 5000,
      collectedAtUtc: now.add(const Duration(seconds: 30)),
    );

    expect(payment.localReceiptCode, startsWith('U3-'));
    expect(payment.localReceiptCode, endsWith('-00001'));
    expect(payment.printCount, 1);
    expect(ReceiptCodeGenerator.copyBadge(payment.printCount), '[نسخة أصلية]');

    sub = (await db.subscriberDao.getById(10))!;
    expect(sub.cachedBalance, 9091);

    final LocalSessionConfig session = (await db.sessionDao.getSessionConfig())!;
    expect(session.hasPendingChanges, isTrue);
    expect(session.receiptCounter, 1);

    // 3. Reprint increments printCount and switches badge to copy
    final int secondPrint = await db.paymentQueueDao.incrementPrintCount(payment.clientReceiptUuid);
    expect(secondPrint, 2);
    expect(ReceiptCodeGenerator.copyBadge(secondPrint), '[نسخة مكررة - رقم 2]');
  });
}
