import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/features/admin_dashboard/data/admin_repository.dart';
import 'package:power_station_app/features/admin_dashboard/domain/admin_dashboard_models.dart';
import 'package:power_station_app/features/admin_dashboard/presentation/admin_dashboard_screen.dart';
import 'package:power_station_app/features/admin_dashboard/presentation/admin_settings_screen.dart';

final class _MockAdminDataSource extends Mock implements AdminDataSource {}

void main() {
  late AppDatabase db;
  late _MockAdminDataSource mockAdmin;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    mockAdmin = _MockAdminDataSource();

    await db.sessionDao.upsertSessionConfig(
      LocalSessionConfigsCompanion.insert(
        id: const Value(1),
        stationId: 1,
        stationName: 'محطة النور',
        stationPhone: '777000100',
        activeBillingCycleId: const Value(5),
        activeCycleName: const Value('الأسبوع 49'),
        activeLockedKwhPrice: const Value(450),
        userId: 1,
        userFullName: 'مدير المحطة',
        userRole: UserRole.admin.code,
        deviceId: 'TABLET-01',
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget wrapScreen(Widget child) => ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          adminRepositoryProvider.overrideWithValue(mockAdmin),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: child),
          ),
        ),
      );

  testWidgets(
    'AdminDashboardScreen renders Amber grace-period license banner with remaining days',
    (WidgetTester tester) async {
      when(() => mockAdmin.fetchDashboard()).thenAnswer(
        (_) async => AppSuccess<AdminDashboardSnapshot>(
          AdminDashboardSnapshot(
            totalUnsettledCustodyAmount: 15000,
            employeeCustodies: const <EmployeeCustodySummary>[],
            license: LicenseSummary(
              status: LicenseStatus.gracePeriod,
              expiresAtUtc: DateTime.utc(2026, 11, 23),
              daysRemaining: 4,
              isPerpetual: false,
              arabicNotice:
                  'انتهى ترخيص المحطة — أنت حالياً في فترة السماح (متبقي 4 يوم). يرجى تجديد الترخيص قبل توقف العمليات الجديدة.',
            ),
          ),
        ),
      );

      await tester.pumpWidget(wrapScreen(const AdminDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('فترة السماح — متبقي 4 يوم'), findsOneWidget);
      expect(find.textContaining('يرجى تجديد الترخيص قبل توقف العمليات الجديدة'), findsOneWidget);
    },
  );

  testWidgets(
    'AdminDashboardScreen renders Crimson expired license banner while keeping dashboard visible',
    (WidgetTester tester) async {
      when(() => mockAdmin.fetchDashboard()).thenAnswer(
        (_) async => AppSuccess<AdminDashboardSnapshot>(
          AdminDashboardSnapshot(
            totalUnsettledCustodyAmount: 25000,
            employeeCustodies: const <EmployeeCustodySummary>[],
            license: LicenseSummary(
              status: LicenseStatus.expired,
              expiresAtUtc: DateTime.utc(2026, 11, 10),
              daysRemaining: 0,
              isPerpetual: false,
              arabicNotice:
                  'انتهت صلاحية ترخيص المحطة وفترة السماح. تم إيقاف القراءات والدورات والمشتركين الجدد مؤقتاً، بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد وكشوفات الحسابات متاحة بالكامل.',
            ),
          ),
        ),
      );

      await tester.pumpWidget(wrapScreen(const AdminDashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('انتهت صلاحية الترخيص وفترة السماح'), findsOneWidget);
      expect(
        find.textContaining('بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AdminSettingsScreen renders License Status Card for both SaaS and Perpetual licenses',
    (WidgetTester tester) async {
      when(() => mockAdmin.fetchDashboard()).thenAnswer(
        (_) async => AppSuccess<AdminDashboardSnapshot>(
          AdminDashboardSnapshot(
            totalUnsettledCustodyAmount: 0,
            employeeCustodies: const <EmployeeCustodySummary>[],
            license: LicenseSummary(
              status: LicenseStatus.active,
              expiresAtUtc: DateTime.utc(2099, 12, 31),
              daysRemaining: 26698,
              isPerpetual: true,
            ),
          ),
        ),
      );

      await tester.pumpWidget(wrapScreen(const AdminSettingsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('حالة الترخيص والاشتراك'), findsOneWidget);
      expect(find.text('نشط'), findsOneWidget);
      expect(find.text('ترخيص دائم'), findsOneWidget);
    },
  );
}
