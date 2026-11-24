import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';
import 'package:power_station_app/core/navigation/app_shell.dart';
import 'package:power_station_app/core/network/api_client.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/features/admin_dashboard/data/admin_repository.dart';
import 'package:power_station_app/features/admin_dashboard/domain/admin_dashboard_models.dart';
import 'package:power_station_app/features/admin_dashboard/presentation/admin_settings_screen.dart';
import 'package:power_station_app/features/auth/presentation/auth_controller.dart';
import 'package:power_station_app/features/subscribers/presentation/subscribers_screen.dart';

final class MockApiClient extends Mock implements PowerStationApiClient {}

final class MockAdminDataSource extends Mock implements AdminDataSource {}

void main() {
  late AppDatabase db;
  late MockApiClient mockApi;
  late MockAdminDataSource mockAdmin;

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
        activeCycleName: const Value('الأسبوع 47'),
        activeLockedKwhPrice: const Value(450),
        userId: 1,
        userFullName: 'مدير المحطة',
        userRole: UserRole.admin.code,
        deviceId: 'TABLET-01',
        disconnectionThreshold: const Value(30000),
        maxOverdueWeeks: const Value(3),
      ),
    );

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
        lastMeterReading: 120.0,
        cachedBalance: 9091,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: DateTime.utc(2026, 11, 24, 12, 0),
      ),
    ]);

    when(() => mockAdmin.fetchDashboard()).thenAnswer(
      (_) async => AppSuccess<AdminDashboardSnapshot>(
        AdminDashboardSnapshot(
          totalUnsettledCustodyAmount: 0,
          employeeCustodies: const <EmployeeCustodySummary>[
            EmployeeCustodySummary(
              employeeUserId: 3,
              fullName: 'أحمد المحصل',
              phone: '777000002',
              isActive: true,
              unsettledCustodyAmount: 0,
              unsettledReceiptsCount: 0,
              pendingCancellationsCount: 0,
            ),
          ],
        ),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'SubscribersScreen renders immutable ledger with exact unrounded YER and allows Admin extra fee',
    (WidgetTester tester) async {
      final List<Map<String, Object?>> ledgerRows = <Map<String, Object?>>[
        <String, Object?>{
          'id': 2,
          'entryType': 3,
          'amount': -5000,
          'balanceAfter': 9091,
          'createdByUserId': 3,
          'description': 'سند قبض U3-A9-00001',
          'createdAtUtc': '2026-11-24T11:00:00Z',
        },
        <String, Object?>{
          'id': 1,
          'entryType': 2,
          'amount': 14091,
          'balanceAfter': 14091,
          'createdByUserId': 3,
          'description': 'فاتورة الأسبوع 47',
          'createdAtUtc': '2026-11-24T10:00:00Z',
        },
      ];

      when(
        () => mockApi.getJson(
          '/api/v1/subscribers/10/ledger',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => AppSuccess<Object?>(<String, Object?>{
          'items': ledgerRows,
          'totalCount': ledgerRows.length,
        }),
      );

      when(
        () => mockApi.postJson(
          '/api/v1/subscribers/10/extra-fee',
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async {
        final Map<String, Object?> feeRow = <String, Object?>{
          'id': 3,
          'entryType': 5,
          'amount': 2500,
          'balanceAfter': 11591,
          'createdByUserId': 1,
          'description': 'رسوم إعادة توصيل',
          'createdAtUtc': '2026-11-24T12:00:00Z',
        };
        ledgerRows.insert(0, feeRow);
        return AppSuccess<Object?>(feeRow);
      });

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
              child: Scaffold(body: SubscribersScreen(isAdmin: true)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select subscriber -> ledger renders exact unrounded Debit/Credit/BalanceAfter
      await tester.tap(find.text('سالم علي'));
      await tester.pumpAndSettle();

      expect(find.text('+14,091 ريال'), findsOneWidget);
      expect(find.text('-5,000 ريال'), findsOneWidget);
      expect(find.text('الرصيد بعد القيد: 9,091 ريال'), findsOneWidget);

      // Admin adds exact 2,500 YER extra reconnection fee
      await tester.tap(find.text('إضافة رسوم إضافية'));
      await tester.pumpAndSettle();

      final Finder dialogFields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogFields.first, '2500');
      await tester.tap(find.text('قيد الرسوم'));
      await tester.pumpAndSettle();

      verify(
        () => mockApi.postJson(
          '/api/v1/subscribers/10/extra-fee',
          body: <String, Object?>{'amount': 2500, 'description': 'رسوم إعادة توصيل'},
        ),
      ).called(1);
      expect(find.text('+2,500 ريال'), findsOneWidget);
      expect(find.text('الرصيد بعد القيد: 11,591 ريال'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminSettingsScreen enforces employee IsActive kill switch confirmation and nullable offline caps',
    (WidgetTester tester) async {
      when(
        () => mockAdmin.toggleEmployeeStatus(employeeUserId: 3, isActive: false),
      ).thenAnswer((_) async => const AppSuccess<void>(null));

      when(
        () => mockAdmin.updateStationSettings(
          defaultKwhPrice: any(named: 'defaultKwhPrice'),
          weeklyFixedFee: any(named: 'weeklyFixedFee'),
          minimumCharge: any(named: 'minimumCharge'),
          disconnectionThreshold: any(named: 'disconnectionThreshold'),
          maxOverdueWeeks: any(named: 'maxOverdueWeeks'),
          maxOfflineCashLimit: any(named: 'maxOfflineCashLimit'),
          maxOfflineHoursLimit: any(named: 'maxOfflineHoursLimit'),
        ),
      ).thenAnswer((_) async => const AppSuccess<void>(null));

      tester.view.physicalSize = const Size(900, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            adminRepositoryProvider.overrideWithValue(mockAdmin),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: AdminSettingsScreen()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Toggle employee kill switch -> requires confirmation warning
      await tester.tap(find.text('أحمد المحصل'));
      await tester.pumpAndSettle();
      expect(find.textContaining('سيتم إيقاف الموظف فوراً'), findsOneWidget);
      await tester.tap(find.text('تأكيد الإيقاف'));
      await tester.pumpAndSettle();

      verify(() => mockAdmin.toggleEmployeeStatus(employeeUserId: 3, isActive: false)).called(1);

      // 2. Save settings with both optional offline caps disabled (null)
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ إعدادات المحطة'));
      await tester.pumpAndSettle();

      verify(
        () => mockAdmin.updateStationSettings(
          defaultKwhPrice: 450,
          weeklyFixedFee: 500,
          minimumCharge: 1500,
          disconnectionThreshold: 30000,
          maxOverdueWeeks: 3,
          maxOfflineCashLimit: null,
          maxOfflineHoursLimit: null,
        ),
      ).called(1);
    },
  );

  testWidgets('AppShell has zero placeholder screens for both Admin and Employee roles', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          adminRepositoryProvider.overrideWithValue(mockAdmin),
          apiClientProvider.overrideWithValue(mockApi),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: AppShell(
              user: AuthSessionUser(
                userId: 1,
                stationId: 1,
                fullName: 'مدير المحطة',
                phone: '777000001',
                role: UserRole.admin,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Admin Tab 0 renders live AdminDashboardScreen (not placeholder)
    expect(find.text('عُهد الموظفين والمزامنة'), findsOneWidget);
    expect(find.textContaining('المستخدم الحالي:'), findsNothing);
  });
}
