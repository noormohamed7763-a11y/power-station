import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';
import 'package:power_station_app/core/printing/receipt_data.dart';
import 'package:power_station_app/core/printing/thermal_printer_service.dart';
import 'package:power_station_app/core/providers/app_providers.dart';
import 'package:power_station_app/core/theme/app_theme.dart';
import 'package:power_station_app/database/app_database.dart';
import 'package:power_station_app/features/collection/presentation/collection_controller.dart';
import 'package:power_station_app/features/collection/presentation/quick_collection_screen.dart';
import 'package:power_station_app/features/custody/presentation/custody_controller.dart';
import 'package:power_station_app/features/field_reading/presentation/field_reading_controller.dart';
import 'package:power_station_app/sync/server_anchored_clock.dart';

final class FakeClock implements MonotonicClock {
  FakeClock(this.elapsedMilliseconds, this.wallClockUtc);

  @override
  int elapsedMilliseconds;

  @override
  DateTime wallClockUtc;
}

final class RecordingPrinterTransport implements ThermalPrinterTransport {
  RecordingPrinterTransport({required this.onWriteVerify});

  final Future<void> Function() onWriteVerify;
  final List<Uint8List> printedPayloads = <Uint8List>[];

  @override
  Future<List<BluetoothPrinterDevice>> getPairedDevices() async =>
      const <BluetoothPrinterDevice>[
        BluetoothPrinterDevice(name: 'RPP02N-58mm', address: '00:11:22:33:44:55'),
      ];

  @override
  Future<void> connect(String address) async {}

  @override
  Future<void> writeBytes(Uint8List bytes) async {
    await onWriteVerify();
    printedPayloads.add(bytes);
  }

  @override
  Future<void> disconnect() async {}
}

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late RecordingPrinterTransport transport;
  late bool paymentWasCommittedBeforePrint;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(5000, DateTime.utc(2026, 11, 24, 12, 0));
    paymentWasCommittedBeforePrint = false;

    transport = RecordingPrinterTransport(
      onWriteVerify: () async {
        // Verify Write-Ahead Print Rule: Payment MUST already exist in SQLite before bytes hit printer
        final List<LocalPaymentsQueueData> queued = await db.paymentQueueDao.getPendingPayments();
        paymentWasCommittedBeforePrint = queued.isNotEmpty;
      },
    );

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
        deviceId: 'ANDROID-01',
        maxOfflineCashLimit: const Value(5000),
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
        fullName: 'سالم علي',
        normalizedName: 'سالم علي'.normalizeArabic(),
        phone: '771111222',
        meterNumber: 'M-100',
        lastMeterReading: 100.0,
        cachedBalance: 0,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: clock.wallClockUtc,
      ),
      LocalSubscribersCompanion.insert(
        id: const Value(11),
        zoneId: 1,
        zoneName: const Value('حارة النصر'),
        subscriptionPlanId: 1,
        routeSequence: 2,
        fullName: 'حسين صالح',
        normalizedName: 'حسين صالح'.normalizeArabic(),
        phone: '771111333',
        meterNumber: 'M-101',
        lastMeterReading: 200.0,
        cachedBalance: 0,
        serviceStatus: ServiceStatus.active.code,
        updatedAtUtc: clock.wallClockUtc,
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'end-to-end offline street reading -> Write-Ahead print -> reprint -> guardrail -> cancellation keeps custody',
    (WidgetTester tester) async {
      final ThermalPrinterService printerService = ThermalPrinterService(
        transport: transport,
        initialSettings: const PrinterSettings(
          selectedDeviceName: 'RPP02N-58mm',
          selectedDeviceAddress: '00:11:22:33:44:55',
          paperWidth: ThermalPaperWidth.mm58,
        ),
      );

      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          appDatabaseProvider.overrideWithValue(db),
          monotonicClockProvider.overrideWithValue(clock),
          thermalPrinterTransportProvider.overrideWithValue(transport),
          thermalPrinterServiceProvider.overrideWithValue(printerService),
        ],
      );
      addTearDown(container.dispose);

      // 1. Field Meter Reading: 100 -> 131.1 kWh * 437 + 500 = 14,091 EXACT YER
      final FieldReadingController readingCtrl =
          container.read(fieldReadingControllerProvider.notifier);
      final CollectionController collectionCtrl =
          container.read(collectionControllerProvider.notifier);

      await tester.runAsync(() async {
        await readingCtrl.loadRoutes();

        final LocalSubscriber sub10 = (await db.subscriberDao.getById(10))!;
        final preview = await readingCtrl.previewBill(
          subscriber: sub10,
          currentReading: 131.1,
          status: ReadingStatus.normal,
        );
        expect(preview.totalInvoiceAmount, 14091);

        final LocalReadingsQueueData? savedReading = await readingCtrl.submitReading(
          subscriber: sub10,
          currentReading: 131.1,
          status: ReadingStatus.normal,
        );
        expect(savedReading, isNotNull);
        expect((await db.subscriberDao.getById(10))!.cachedBalance, 14091);

        // 2. Instant Street Collection (5,000 YER -> hits 5,000 cash cap AFTER this payment)
        await collectionCtrl.selectSubscriberById(
          10,
          readingSnapshot: StreetReadingSnapshot(
            previousReading: savedReading!.previousReading,
            currentReading: savedReading.currentReading,
            consumption: savedReading.consumption,
          ),
        );

        final ReceiptData? receipt = await collectionCtrl.collectAndPrint(amountPaid: 5000);
        expect(receipt, isNotNull);
        expect(paymentWasCommittedBeforePrint, isTrue);
        expect(transport.printedPayloads, hasLength(1));
        expect(receipt!.printCount, 1);
        expect(receipt.copyBadge, '[نسخة أصلية]');
        expect((await db.subscriberDao.getById(10))!.cachedBalance, 9091);

        // 3. Reprint increments printCount to 2 WITHOUT duplicating the payment
        await collectionCtrl.reprintLastReceipt();
        expect(transport.printedPayloads, hasLength(2));
        expect(container.read(collectionControllerProvider).lastReceipt!.printCount, 2);
        expect(
          container.read(collectionControllerProvider).lastReceipt!.copyBadge,
          '[نسخة مكررة - رقم 2]',
        );
        expect(await db.paymentQueueDao.getPendingPayments(), hasLength(1));
      });

      // 4. OfflineGuardrail breached (5,000 / 5,000): QuickCollectionScreen blocks cash collection
      //    while Field Reading remains 100% unlocked!
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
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

      expect(find.textContaining('تم بلوغ الحد الأقصى للتحصيل بدون إنترنت'), findsOneWidget);

      await tester.runAsync(() async {
        // Meter reading on subscriber #11 STILL succeeds even while collection is blocked
        final LocalSubscriber sub11 = (await db.subscriberDao.getById(11))!;
        final LocalReadingsQueueData? readingWhileCapped = await readingCtrl.submitReading(
          subscriber: sub11,
          currentReading: 210.0,
          status: ReadingStatus.normal,
        );
        expect(readingWhileCapped, isNotNull);

        // 5. Employee requests cancellation -> PendingCancellation while amount REMAINS in custody
        final CustodyController custodyCtrl = container.read(custodyControllerProvider.notifier);
        await custodyCtrl.loadCustody(3);
        expect(container.read(custodyControllerProvider).totalCustodyInHand, 5000);

        final String paymentUuid =
            container.read(custodyControllerProvider).receipts.first.clientReceiptUuid;
        await custodyCtrl.requestCancellation(
          clientReceiptUuid: paymentUuid,
          reason: 'خطأ في المبلغ المدفوع',
        );

        final EmployeeCustodyState custodyAfter = container.read(custodyControllerProvider);
        expect(custodyAfter.receipts.first.status, PaymentStatus.pendingCancellation);
        expect(custodyAfter.pendingCancellationTotal, 5000);
        expect(custodyAfter.totalCustodyInHand, 5000);
      });
    },
  );
}
