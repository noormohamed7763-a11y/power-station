import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/theme/app_colors.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/core/widgets/adaptive_master_detail_layout.dart';
import 'package:power_station_app/core/widgets/rial_amount_text.dart';
import 'package:power_station_app/core/widgets/sync_status_banner.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: child),
        ),
      );

  group('RialAmountText', () {
    testWidgets('formats exact unrounded YER with semantic colors for debt, zero, and credit', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            children: <Widget>[
              RialAmountText(amount: 14091),
              RialAmountText(amount: 0),
              RialAmountText(amount: -3173),
            ],
          ),
        ),
      );

      final Text debtText = tester.widget<Text>(find.text('14,091 ريال'));
      expect(debtText.style?.color, AppColors.danger);

      final Text zeroText = tester.widget<Text>(find.text('0 ريال'));
      expect(zeroText.style?.color, AppColors.primaryNavy);

      final Text creditText = tester.widget<Text>(find.text('-3,173 ريال'));
      expect(creditText.style?.color, AppColors.success);
    });
  });

  group('SyncStatusBanner', () {
    testWidgets('renders synced, pending count, and capReached states cleanly', (
      WidgetTester tester,
    ) async {
      var syncTapped = false;

      await tester.pumpWidget(
        wrap(
          SyncStatusBanner(
            status: SyncBannerStatus.pending,
            pendingCount: 7,
            onSyncNow: () => syncTapped = true,
          ),
        ),
      );

      expect(find.text('توجد 7 عمليات بانتظار المزامنة'), findsOneWidget);
      await tester.tap(find.text('مزامنة الآن'));
      expect(syncTapped, isTrue);

      await tester.pumpWidget(
        wrap(
          const SyncStatusBanner(status: SyncBannerStatus.capReached),
        ),
      );
      expect(find.textContaining('تم بلوغ حد العمل بدون إنترنت'), findsOneWidget);

      await tester.pumpWidget(
        wrap(
          const SyncStatusBanner(status: SyncBannerStatus.synced),
        ),
      );
      expect(find.text('البيانات متزامنة بالكامل'), findsOneWidget);
    });
  });

  group('AdaptiveMasterDetailLayout', () {
    testWidgets('renders single column on phone (390px) and split view on tablet (900px)', (
      WidgetTester tester,
    ) async {
      const Widget layout = AdaptiveMasterDetailLayout(
        master: Text('MASTER_PANE'),
        detail: Text('DETAIL_PANE'),
      );

      // Phone width (390px) -> master only
      await tester.pumpWidget(
        wrap(
          const SizedBox(width: 390, height: 700, child: layout),
        ),
      );
      expect(find.text('MASTER_PANE'), findsOneWidget);
      expect(find.text('DETAIL_PANE'), findsNothing);

      // Tablet width (900px) -> both panes visible side by side
      await tester.pumpWidget(
        wrap(
          const SizedBox(width: 900, height: 700, child: layout),
        ),
      );
      expect(find.text('MASTER_PANE'), findsOneWidget);
      expect(find.text('DETAIL_PANE'), findsOneWidget);
    });
  });
}
