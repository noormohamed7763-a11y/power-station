import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:power_station_app/core/errors/app_result.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/features/admin_dashboard/data/admin_repository.dart';
import 'package:power_station_app/features/admin_dashboard/domain/admin_dashboard_models.dart';
import 'package:power_station_app/features/admin_dashboard/presentation/admin_dashboard_screen.dart';

final class MockAdminDataSource extends Mock implements AdminDataSource {}

void main() {
  late MockAdminDataSource mockAdmin;

  setUp(() {
    mockAdmin = MockAdminDataSource();
  });

  AdminDashboardSnapshot sampleDashboard({
    int custody = 18500,
    bool includePending = true,
  }) =>
      AdminDashboardSnapshot(
        totalUnsettledCustodyAmount: custody,
        employeeCustodies: <EmployeeCustodySummary>[
          EmployeeCustodySummary(
            employeeUserId: 3,
            fullName: 'أحمد المحصل',
            phone: '777000002',
            isActive: true,
            lastSyncAtUtc: DateTime.now().toUtc().subtract(const Duration(minutes: 10)),
            unsettledCustodyAmount: custody,
            unsettledReceiptsCount: custody > 0 ? 3 : 0,
            pendingCancellationsCount: includePending ? 1 : 0,
          ),
        ],
        pendingCancellations: includePending
            ? <PendingCancellationItem>[
                PendingCancellationItem(
                  paymentId: 42,
                  localReceiptCode: 'U3-A9-00012',
                  subscriberId: 10,
                  collectedByUserId: 3,
                  amountPaid: 4500,
                  cancellationReason: 'خطأ في المبلغ المدفوع',
                  collectedAtUtc: DateTime.utc(2026, 11, 24, 9, 30),
                ),
              ]
            : const <PendingCancellationItem>[],
        disconnectionList: const <DisconnectionCandidateItem>[
          DisconnectionCandidateItem(
            subscriberId: 11,
            fullName: 'صالح مديون',
            phone: '771111112',
            meterNumber: 'M-102',
            cachedBalance: 35000,
            unpaidOverdueWeeks: 1,
            exceedsDebtThreshold: true,
            exceedsOverdueWeeks: false,
          ),
          DisconnectionCandidateItem(
            subscriberId: 12,
            fullName: 'قاسم متأخر',
            phone: '771111113',
            meterNumber: 'M-103',
            cachedBalance: 9000,
            unpaidOverdueWeeks: 4,
            exceedsDebtThreshold: false,
            exceedsOverdueWeeks: true,
          ),
        ],
      );

  Widget buildScreen() => ProviderScope(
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
      );

  testWidgets(
    'renders custody, pending cancellations, dual disconnection badges, approves cancellation, and settles custody',
    (WidgetTester tester) async {
      var currentDashboard = sampleDashboard();
      when(() => mockAdmin.fetchDashboard()).thenAnswer(
        (_) async => AppSuccess<AdminDashboardSnapshot>(currentDashboard),
      );
      when(() => mockAdmin.approvePaymentCancellation(42)).thenAnswer((_) async {
        currentDashboard = sampleDashboard(custody: 14000, includePending: false);
        return const AppSuccess<void>(null);
      });
      when(
        () => mockAdmin.settleEmployeeCustody(
          employeeUserId: 3,
          notes: any(named: 'notes'),
        ),
      ).thenAnswer((_) async {
        currentDashboard = sampleDashboard(custody: 0, includePending: false);
        return AppSuccess<SettlementReceiptSummary>(
          SettlementReceiptSummary(
            settlementId: 99,
            employeeUserId: 3,
            totalCollectedAmount: 14000,
            receiptsCount: 2,
            settledAtUtc: DateTime.utc(2026, 11, 24, 15, 0),
          ),
        );
      });

      // Tablet width so all cards render side-by-side without scrolling off-screen
      tester.view.physicalSize = const Size(1100, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildScreen());
      await tester.pumpAndSettle();

      // 1. Verify employee custody, pending cancellation, and dual disconnection badges
      expect(find.text('أحمد المحصل'), findsOneWidget);
      expect(find.text('18,500 ريال'), findsAtLeastNWidgets(1));
      expect(find.text('سند: U3-A9-00012'), findsOneWidget);
      expect(find.text('تجاوز سقف المديونية'), findsOneWidget);
      expect(find.text('تجاوز أسابيع التأخير'), findsOneWidget);

      // 2. Approve pending cancellation -> confirmation warning -> calls approvePaymentCancellation(42)
      await tester.tap(find.text('اعتماد الإلغاء'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('سيتم عكس القيد وإعادة المبلغ إلى مديونية المشترك'),
        findsOneWidget,
      );
      await tester.tap(find.text('تأكيد اعتماد الإلغاء'));
      await tester.pumpAndSettle();

      verify(() => mockAdmin.approvePaymentCancellation(42)).called(1);
      expect(find.text('14,000 ريال'), findsAtLeastNWidgets(1));

      // 3. Settle employee custody -> confirmation -> calls settleEmployeeCustody(3) -> custody becomes 0
      await tester.tap(find.text('تصفية العهدة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اعتماد وتصفية العهدة'));
      await tester.pumpAndSettle();

      verify(
        () => mockAdmin.settleEmployeeCustody(
          employeeUserId: 3,
          notes: any(named: 'notes'),
        ),
      ).called(1);
      expect(find.text('0 ريال'), findsAtLeastNWidgets(1));
    },
  );
}
