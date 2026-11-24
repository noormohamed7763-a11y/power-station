import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:power_station_app/features/admin_dashboard/presentation/admin_dashboard_screen.dart';
import 'package:power_station_app/features/admin_sms/data/admin_sms_repository.dart';
import 'package:power_station_app/features/admin_sms/presentation/admin_sms_screen.dart';
import 'package:power_station_app/features/auth/presentation/auth_controller.dart';
import 'package:power_station_app/features/subscriber_import/data/import_file_picker.dart';
import 'package:power_station_app/features/subscriber_import/data/subscriber_import_repository.dart';
import 'package:power_station_app/features/subscriber_import/presentation/subscriber_import_screen.dart';
import 'package:power_station_app/features/subscribers/presentation/subscribers_screen.dart';

final class MockAdminDataSource extends Mock implements AdminDataSource {}

final class MockAdminSmsDataSource extends Mock implements AdminSmsDataSource {}

final class MockSubscriberImportDataSource extends Mock
    implements SubscriberImportDataSource {}

final class MockImportFilePicker extends Mock implements ImportFilePicker {}

final class MockApiClient extends Mock implements PowerStationApiClient {}

void main() {
  late AppDatabase db;
  late MockAdminDataSource mockAdmin;
  late MockAdminSmsDataSource mockSms;
  late MockSubscriberImportDataSource mockImport;
  late MockImportFilePicker mockPicker;
  late MockApiClient mockApi;

  final DateTime baseTime = DateTime.utc(2026, 11, 24, 15, 0);

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    mockAdmin = MockAdminDataSource();
    mockSms = MockAdminSmsDataSource();
    mockImport = MockSubscriberImportDataSource();
    mockPicker = MockImportFilePicker();
    mockApi = MockApiClient();

    await db.sessionDao.upsertSessionConfig(
      LocalSessionConfigsCompanion.insert(
        id: const Value(1),
        stationId: 1,
        stationName: 'محطة النور',
        stationPhone: '777000100',
        activeBillingCycleId: const Value(5),
        activeCycleName: const Value('الأسبوع 48'),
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

  testWidgets(
    'AdminDashboardScreen renders Crimson SMS Gateway paused alert when isGatewayPaused == true',
    (WidgetTester tester) async {
      when(() => mockAdmin.fetchDashboard()).thenAnswer(
        (_) async => AppSuccess<AdminDashboardSnapshot>(
          AdminDashboardSnapshot(
            totalUnsettledCustodyAmount: 0,
            employeeCustodies: const <EmployeeCustodySummary>[],
            smsStatus: const SmsStatusSummary(
              isSmsEnabled: true,
              hasGatewayApiKey: true,
              isGatewayPaused: true,
              consecutiveFailures: 5,
              pendingCount: 12,
              failedCount: 5,
              alertMessageArabic:
                  'تنبيه هام: تم إيقاف بوابة الرسائل تلقائياً بعد 5 إخفاقات متتالية.',
            ),
          ),
        ),
      );

      bool openedSmsManagement = false;
      tester.view.physicalSize = const Size(1100, 900);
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
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: AdminDashboardScreen(
                  onOpenSmsManagement: () => openedSmsManagement = true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('تم إيقاف بوابة الرسائل تلقائياً بعد 5 إخفاقات متتالية'),
        findsOneWidget,
      );
      await tester.tap(find.text('فتح إدارة SMS'));
      await tester.pumpAndSettle();
      expect(openedSmsManagement, isTrue);
    },
  );

  testWidgets(
    'AdminSmsScreen displays metrics, rotates key once with copy button, resumes gateway, retries failed, and dispatches warnings',
    (WidgetTester tester) async {
      String? copiedClipboardText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          final Map<Object?, Object?> args = call.arguments as Map<Object?, Object?>;
          copiedClipboardText = args['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      bool gatewayPaused = true;
      int failedCount = 3;

      SmsOutboxOverview buildOverview() => SmsOutboxOverview(
            summary: SmsStatusSummary(
              isSmsEnabled: true,
              sendPhoneChangeAlertToOldNumber: true,
              hasGatewayApiKey: true,
              isGatewayPaused: gatewayPaused,
              consecutiveFailures: gatewayPaused ? 5 : 0,
              pendingCount: 9,
              sentTodayCount: 42,
              failedCount: failedCount,
              lastHeartbeatUtc: baseTime,
              alertMessageArabic: gatewayPaused
                  ? 'توقفت بوابة الرسائل بعد 5 محاولات فاشلة متتالية — تحقق من رصيد الباقة أو الشبكة'
                  : null,
            ),
            recentMessages: <SmsOutboxMessageItem>[
              SmsOutboxMessageItem(
                id: 101,
                recipientPhone: '771234567',
                messageBody: 'محطة النور: تم استلام 5,000 ريال بموجب سند (U3-A1-01).',
                messageType: SmsMessageType.paymentReceipt,
                priority: SmsPriority.critical,
                status: SmsStatus.pending,
                attemptCount: 0,
                createdAtUtc: baseTime,
              ),
              SmsOutboxMessageItem(
                id: 102,
                recipientPhone: '779999888',
                messageBody: 'محطة النور: فاتورة الأسبوع 48 بقيمة 12,000 ريال.',
                messageType: SmsMessageType.weeklyInvoice,
                priority: SmsPriority.normal,
                status: SmsStatus.failed,
                attemptCount: 2,
                lastError: 'نفاد رصيد الرسائل في الشريحة',
                createdAtUtc: baseTime,
              ),
            ],
          );

      when(() => mockSms.fetchOverview()).thenAnswer(
        (_) async => AppSuccess<SmsOutboxOverview>(buildOverview()),
      );
      when(() => mockSms.resumeGateway()).thenAnswer((_) async {
        gatewayPaused = false;
        return const AppSuccess<void>(null);
      });
      when(() => mockSms.retryFailed()).thenAnswer((_) async {
        failedCount = 0;
        return const AppSuccess<int>(3);
      });
      when(() => mockSms.rotateGatewayKey()).thenAnswer(
        (_) async => AppSuccess<RotatedGatewayKey>(
          RotatedGatewayKey(
            plaintextApiKey: 'psgw_secret_station_key_2026',
            generatedAtUtc: baseTime,
          ),
        ),
      );
      when(() => mockSms.enqueueDisconnectionWarnings()).thenAnswer(
        (_) async => const AppSuccess<DisconnectionWarningsDispatchResult>(
          DisconnectionWarningsDispatchResult(
            enqueuedCount: 6,
            skippedAlreadyQueuedCount: 1,
          ),
        ),
      );

      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            adminSmsRepositoryProvider.overrideWithValue(mockSms),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: AdminSmsScreen(standaloneScaffold: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Metrics & paused banner
      expect(find.text('9'), findsOneWidget);
      expect(find.text('42'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('حرج'), findsOneWidget);
      expect(find.textContaining('توقفت بوابة الرسائل بعد 5 محاولات فاشلة'), findsOneWidget);

      // 2. Resume paused gateway
      await tester.tap(find.text('استئناف البوابة'));
      await tester.pumpAndSettle();
      verify(() => mockSms.resumeGateway()).called(1);
      expect(find.text('استئناف البوابة'), findsNothing);

      // 3. Rotate X-Gateway-Key -> reveal once & copy to clipboard
      await tester.tap(find.text('توليد / تدوير مفتاح البوابة (X-Gateway-Key)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد التوليد'));
      await tester.pumpAndSettle();

      expect(find.text('psgw_secret_station_key_2026'), findsOneWidget);
      await tester.tap(find.text('نسخ المفتاح'));
      await tester.pumpAndSettle();
      expect(copiedClipboardText, 'psgw_secret_station_key_2026');
      await tester.tap(find.text('إغلاق'));
      await tester.pumpAndSettle();

      // 4. Retry failed SMS & dispatch disconnection warnings
      await tester.tap(find.text('إعادة محاولة الفاشلة'));
      await tester.pumpAndSettle();
      verify(() => mockSms.retryFailed()).called(1);

      await tester.tap(find.text('إرسال إنذارات الفصل للمستحقين'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الإدراج'));
      await tester.pumpAndSettle();
      verify(() => mockSms.enqueueDisconnectionWarnings()).called(1);
      expect(find.textContaining('تم إدراج 6 رسالة إنذار فصل'), findsOneWidget);
    },
  );

  testWidgets(
    'SubscriberImportScreen blocks commit on invalid rows, then commits clean file and syncs into local Drift SQLite',
    (WidgetTester tester) async {
      final Uint8List badBytes = Uint8List.fromList(<int>[1, 2, 3]);
      final Uint8List cleanBytes = Uint8List.fromList(<int>[4, 5, 6]);

      int pickAttempt = 0;
      when(() => mockPicker.pickImportFile()).thenAnswer((_) async {
        pickAttempt++;
        return pickAttempt == 1
            ? PickedImportFile(fileName: 'invalid.xlsx', bytes: badBytes)
            : PickedImportFile(fileName: 'clean_subscribers.xlsx', bytes: cleanBytes);
      });

      when(
        () => mockImport.previewImport(fileName: 'invalid.xlsx', bytes: badBytes),
      ).thenAnswer(
        (_) async => AppSuccess<SubscriberImportPreview>(
          SubscriberImportPreview(
            totalRows: 4,
            validCount: 2,
            invalidCount: 2,
            newZonesToCreate: const <String>['حارة الوحدة'],
            errors: <SubscriberImportRowError>[
              SubscriberImportRowError(
                rowNumber: 3,
                meterNumber: 'M-201',
                messages: const <String>['رقم العداد (M-201) مكرر داخل نفس الملف.'],
              ),
              SubscriberImportRowError(
                rowNumber: 5,
                meterNumber: 'M-205',
                messages: const <String>[
                  'الرصيد الافتتاحي يجب أن يكون عدداً صحيحاً بالريال اليمني بدون كسور.',
                ],
              ),
            ],
          ),
        ),
      );

      when(
        () => mockImport.previewImport(fileName: 'clean_subscribers.xlsx', bytes: cleanBytes),
      ).thenAnswer(
        (_) async => AppSuccess<SubscriberImportPreview>(
          SubscriberImportPreview(
            totalRows: 2,
            validCount: 2,
            invalidCount: 0,
            newZonesToCreate: const <String>['حارة الوحدة'],
          ),
        ),
      );

      when(
        () => mockImport.commitImport(fileName: 'clean_subscribers.xlsx', bytes: cleanBytes),
      ).thenAnswer(
        (_) async => const AppSuccess<SubscriberImportCommitSummary>(
          SubscriberImportCommitSummary(
            totalRows: 2,
            importedCount: 2,
            skippedInvalidCount: 0,
            createdZonesCount: 1,
            openingLedgerEntriesCount: 1,
          ),
        ),
      );

      // Stub SyncEngine pull so newly imported subscribers populate local Drift SQLite
      when(() => mockApi.checkHealth()).thenAnswer((_) async => true);
      when(() => mockApi.pullSync(sinceUtc: any(named: 'sinceUtc'))).thenAnswer(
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
              <String, Object?>{'id': 2, 'name': 'حارة الوحدة', 'sortOrder': 2},
            ],
            'subscriptionPlans': <Object?>[],
            'subscribers': <Object?>[
              <String, Object?>{
                'id': 501,
                'zoneId': 2,
                'subscriptionPlanId': 1,
                'routeSequence': 1,
                'fullName': 'إبراهيم القاضي',
                'normalizedName': 'إبراهيم القاضي'.normalizeArabic(),
                'phone': '775111222',
                'meterNumber': 'M-501',
                'lastMeterReading': 200.0,
                'cachedBalance': 14091,
                'serviceStatus': 1,
                'updatedAtUtc': baseTime.toIso8601String(),
              },
            ],
            'serverTimeUtc': baseTime.toIso8601String(),
          },
          serverTimeUtc: baseTime,
        ),
      );

      tester.view.physicalSize = const Size(1000, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(mockApi),
            subscriberImportRepositoryProvider.overrideWithValue(mockImport),
            importFilePickerProvider.overrideWithValue(mockPicker),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: SubscriberImportScreen(standaloneScaffold: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Pick invalid file -> shows row errors & disables Commit button
      await tester.tap(find.text('اختيار ملف Excel / CSV'));
      await tester.pumpAndSettle();

      expect(find.text('صف 3'), findsOneWidget);
      expect(find.textContaining('رقم العداد (M-201) مكرر داخل نفس الملف'), findsOneWidget);

      final ElevatedButton disabledCommitBtn = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('اعتماد واستيراد المشتركين'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(disabledCommitBtn.onPressed, isNull);

      // 2. Pick clean file -> enables Commit -> confirm -> commits & syncs to local Drift SQLite
      await tester.tap(find.text('اختيار ملف Excel / CSV'));
      await tester.pumpAndSettle();

      final ElevatedButton enabledCommitBtn = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('اعتماد واستيراد المشتركين'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(enabledCommitBtn.onPressed, isNotNull);

      await tester.tap(find.text('اعتماد واستيراد المشتركين'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الاعتماد'));
      await tester.pumpAndSettle();

      verify(
        () => mockImport.commitImport(fileName: 'clean_subscribers.xlsx', bytes: cleanBytes),
      ).called(1);
      expect(find.textContaining('تم استيراد 2 مشترك بنجاح'), findsOneWidget);

      final LocalSubscriber? syncedSub = await db.subscriberDao.getById(501);
      expect(syncedSub, isNotNull);
      expect(syncedSub!.fullName, 'إبراهيم القاضي');
      expect(syncedSub.cachedBalance, 14091);
    },
  );

  testWidgets('Employee role has ZERO access to Admin SMS or Bulk Import controls', (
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
            child: AppShell(
              user: AuthSessionUser(
                userId: 3,
                stationId: 1,
                fullName: 'أحمد المحصل',
                phone: '777000002',
                role: UserRole.employee,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لوحة المتابعة'), findsNothing);
    expect(find.text('الإدارة'), findsNothing);
    expect(find.text('إدارة رسائل SMS وبوابة الإرسال'), findsNothing);
    expect(find.text('استيراد Excel'), findsNothing);

    // Also verify SubscribersScreen(isAdmin: false) hides Admin import & extra-fee buttons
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
            child: Scaffold(body: SubscribersScreen(isAdmin: false)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('استيراد Excel'), findsNothing);
  });
}
