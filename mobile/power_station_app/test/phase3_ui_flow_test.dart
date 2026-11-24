import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';
import 'package:power_station_app/core/network/api_client.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/features/admin_dashboard/data/admin_repository.dart';
import 'package:power_station_app/features/admin_dashboard/domain/admin_dashboard_models.dart';
import 'package:power_station_app/features/admin_dashboard/presentation/admin_dashboard_screen.dart';
import 'package:power_station_app/features/collection/presentation/quick_collection_screen.dart';
import 'package:power_station_app/features/field_reading/presentation/field_reading_screen.dart';
import 'package:power_station_app/features/subscribers/presentation/subscribers_screen.dart';

final class MockApiClient extends Mock implements PowerStationApiClient {}

final class MockAdminDataSource extends Mock implements AdminDataSource {}

void main() {
  late AppDatabase db;
  late MockApiClient mockApi;
  late MockAdminDataSource mockAdmin;

  final DateTime baseTime = DateTime.utc(2026, 11, 24, 12, 0);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    mockApi = MockApiClient();
    mockAdmin = MockAdminDataSource();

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
        deviceId: 'ANDROID-01',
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
        fullName: 'سالم قاسم',
        normalizedName: 'سالم قاسم'.normalizeArabic(),
        phone: '779999999',
        previousPhone: const Value('771111222'),
        meterNumber: 'M-100',
        lastMeterReading: 200.0,
        cachedBalance: 8000,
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
        cachedBalance: 0,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: baseTime,
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('QuickCollectionScreen renders [تم تحديث الرقم إلى: ...] badge on old-phone match', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(mockApi),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: QuickCollectionScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Search using the subscriber's old phone number
    await tester.enterText(find.byType(TextField).first, '771111222');
    await tester.pumpAndSettle();

    expect(find.text('سالم قاسم'), findsOneWidget);
    expect(find.text('[تم تحديث الرقم إلى: 779999999]'), findsOneWidget);
  });

  testWidgets(
    'SubscribersScreen phone update shows non-blocking multi-meter confirmation warning and commits offline',
    (WidgetTester tester) async {
      when(
        () => mockApi.getJson(
          '/api/v1/subscribers/10/ledger',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => const AppSuccess<Object?>(<String, Object?>{
          'items': <Object?>[],
          'totalCount': 0,
        }),
      );
      when(() => mockApi.getJson('/api/v1/subscribers/10/phone-history')).thenAnswer(
        (_) async => const AppSuccess<Object?>(<Object?>[]),
      );

      tester.view.physicalSize = const Size(1050, 850);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(mockApi),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: SubscribersScreen(isAdmin: true)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('سالم قاسم'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('تحديث الهاتف'));
      await tester.pumpAndSettle();

      final Finder dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );

      // Enter phone already belonging to subscriber 11 (M-SHOP)
      await tester.enterText(dialogFields.at(0), '777555666');
      await tester.enterText(dialogFields.at(1), 'توحيد رقم المالك');
      await tester.tap(find.text('حفظ الرقم الجديد'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'هذا الرقم مرتبط مسبقاً بعداد رقم [M-SHOP] باسم [عبدالله التاجر - محل]، هل هما لنفس المشترك؟',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('نعم، تأكيد الحفظ'));
      await tester.pumpAndSettle();

      final LocalSubscriber updated = (await db.subscriberDao.getById(10))!;
      expect(updated.phone, '777555666');
      expect(updated.previousPhone, '779999999');
    },
  );

  testWidgets('FieldReadingScreen displays live Amber anomaly warning on sharp consumption spike', (
    WidgetTester tester,
  ) async {
    // Seed 2 historical normal readings (20 kWh and 24 kWh -> baseline 22 kWh)
    await db.into(db.localReadingsQueue).insert(
          LocalReadingsQueueCompanion.insert(
            clientUuid: 'hist-1',
            subscriberId: 10,
            previousReading: 156,
            currentReading: 176,
            consumption: 20,
            readingStatus: ReadingStatus.normal.code,
            estimatedAmount: 9500,
            readAtUtc: baseTime.subtract(const Duration(days: 14)),
            deviceId: 'ANDROID-01',
            syncStatus: Value(SyncStatus.synced.code),
          ),
        );
    await db.into(db.localReadingsQueue).insert(
          LocalReadingsQueueCompanion.insert(
            clientUuid: 'hist-2',
            subscriberId: 10,
            previousReading: 176,
            currentReading: 200,
            consumption: 24,
            readingStatus: ReadingStatus.normal.code,
            estimatedAmount: 11300,
            readAtUtc: baseTime.subtract(const Duration(days: 7)),
            deviceId: 'ANDROID-01',
            syncStatus: Value(SyncStatus.synced.code),
          ),
        );

    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: FieldReadingScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('سالم قاسم'));
    await tester.pumpAndSettle();

    // Enter 275 -> consumption = 75 kWh (>= 44 kWh and delta 53 >= 15) -> SharpSpike!
    final Finder sheetField = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(sheetField, '275');
    await tester.pumpAndSettle();

    expect(find.textContaining('تنبيه ارتفاع حاد في الاستهلاك'), findsOneWidget);
  });

  testWidgets('AdminDashboardScreen renders FieldAlerts tabs (anomalies, phone changes, meter replacements)', (
    WidgetTester tester,
  ) async {
    when(() => mockAdmin.fetchDashboard()).thenAnswer(
      (_) async => AppSuccess<AdminDashboardSnapshot>(
        AdminDashboardSnapshot(
          totalUnsettledCustodyAmount: 0,
          employeeCustodies: const <EmployeeCustodySummary>[],
          fieldAlerts: FieldAlertsSnapshot(
            consumptionAnomalies: <ReadingAnomalyAlertItem>[
              ReadingAnomalyAlertItem(
                readingId: 1,
                subscriberId: 10,
                subscriberName: 'سالم قاسم',
                meterNumber: 'M-100',
                readByUserId: 3,
                employeeName: 'أحمد المحصل',
                previousReading: 200,
                currentReading: 290,
                consumption: 90,
                anomalyType: ReadingAnomalyType.sharpSpike,
                anomalyNotes: 'ارتفاع حاد في الاستهلاك (90 ك.و مقابل متوسط 22 ك.و).',
                readAtUtc: baseTime,
              ),
            ],
            phoneChanges: <PhoneChangeAlertItem>[
              PhoneChangeAlertItem(
                historyId: 1,
                subscriberId: 10,
                subscriberName: 'سالم قاسم',
                meterNumber: 'M-100',
                oldPhone: '771111222',
                newPhone: '779999999',
                changedByUserId: 3,
                employeeName: 'أحمد المحصل',
                reason: 'تغيير شريحة المشترك',
                changedAtUtc: baseTime,
              ),
            ],
            meterReplacements: <MeterReplacementAlertItem>[
              MeterReplacementAlertItem(
                replacementId: 1,
                subscriberId: 10,
                subscriberName: 'سالم قاسم',
                oldMeterNumber: 'OLD-99',
                newMeterNumber: 'M-100',
                replacementType: MeterReplacementType.burntOrFaulty,
                oldMeterFinalReading: 540,
                newMeterInitialReading: 0,
                replacedByUserId: 3,
                employeeName: 'أحمد المحصل',
                reason: 'احتراق العداد القديم',
                replacedAtUtc: baseTime,
              ),
            ],
          ),
        ),
      ),
    );

    tester.view.physicalSize = const Size(1100, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          adminRepositoryProvider.overrideWithValue(mockAdmin),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: AdminDashboardScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تنبيهات الميدان والرقابة'), findsOneWidget);
    // Tab 0 (default): anomalies
    expect(find.text('ارتفاع حاد'), findsOneWidget);
    expect(find.textContaining('ارتفاع حاد في الاستهلاك (90 ك.و'), findsOneWidget);

    // Switch to Tab 1: phone changes
    await tester.tap(find.textContaining('تغييرات أرقام الهواتف'));
    await tester.pumpAndSettle();
    expect(find.text('من 771111222 إلى 779999999'), findsOneWidget);

    // Switch to Tab 2: meter replacements
    await tester.tap(find.textContaining('عمليات تبديل وتصفير العدادات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('OLD-99 -> M-100'), findsOneWidget);
  });
}
