import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/printing/receipt_data.dart';
import '../../../core/printing/thermal_printer_service.dart';
import '../../../core/providers/app_providers.dart';
import '../../../database/app_database.dart';

final class EmployeeReceiptItem {
  const EmployeeReceiptItem({
    required this.clientReceiptUuid,
    required this.localReceiptCode,
    required this.subscriberId,
    required this.subscriberName,
    required this.meterNumber,
    required this.zoneName,
    required this.amountPaid,
    required this.printCount,
    required this.status,
    required this.syncStatus,
    required this.collectedAtUtc,
  });

  final String clientReceiptUuid;
  final String localReceiptCode;
  final int subscriberId;
  final String subscriberName;
  final String meterNumber;
  final String zoneName;
  final int amountPaid;
  final int printCount;
  final PaymentStatus status;
  final SyncStatus syncStatus;
  final DateTime collectedAtUtc;
}

final class EmployeeCustodyState {
  EmployeeCustodyState({
    this.activeCustodyTotal = 0,
    this.pendingCancellationTotal = 0,
    this.unsyncedCount = 0,
    this.lastSyncAtUtc,
    List<EmployeeReceiptItem> receipts = const <EmployeeReceiptItem>[],
    this.isLoading = false,
    this.statusMessage,
  }) : receipts = UnmodifiableListView<EmployeeReceiptItem>(receipts);

  final int activeCustodyTotal;
  final int pendingCancellationTotal;
  final int unsyncedCount;
  final DateTime? lastSyncAtUtc;
  final UnmodifiableListView<EmployeeReceiptItem> receipts;
  final bool isLoading;
  final String? statusMessage;

  /// Per AGENTS.md Section 6.5: PendingCancellation receipts REMAIN in employee custody
  /// until Admin reviews the physical receipt and approves cancellation.
  int get totalCustodyInHand => activeCustodyTotal + pendingCancellationTotal;

  EmployeeCustodyState copyWith({
    int? activeCustodyTotal,
    int? pendingCancellationTotal,
    int? unsyncedCount,
    DateTime? lastSyncAtUtc,
    List<EmployeeReceiptItem>? receipts,
    bool? isLoading,
    String? statusMessage,
    bool clearStatus = false,
  }) =>
      EmployeeCustodyState(
        activeCustodyTotal: activeCustodyTotal ?? this.activeCustodyTotal,
        pendingCancellationTotal: pendingCancellationTotal ?? this.pendingCancellationTotal,
        unsyncedCount: unsyncedCount ?? this.unsyncedCount,
        lastSyncAtUtc: lastSyncAtUtc ?? this.lastSyncAtUtc,
        receipts: receipts ?? this.receipts,
        isLoading: isLoading ?? this.isLoading,
        statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      );
}

final NotifierProvider<CustodyController, EmployeeCustodyState> custodyControllerProvider =
    NotifierProvider<CustodyController, EmployeeCustodyState>(CustodyController.new);

final class CustodyController extends Notifier<EmployeeCustodyState> {
  int? _currentUserId;

  @override
  EmployeeCustodyState build() => EmployeeCustodyState();

  Future<void> loadCustody(int employeeUserId) async {
    _currentUserId = employeeUserId;
    state = state.copyWith(isLoading: true, clearStatus: true);

    final AppDatabase db = ref.read(appDatabaseProvider);
    final LocalSessionConfig? session = await db.sessionDao.getSessionConfig();
    final List<LocalPaymentsQueueData> rows =
        await db.paymentQueueDao.getReceiptsByCollector(employeeUserId);
    final List<LocalReadingsQueueData> pendingReadings =
        await db.readingQueueDao.getPendingReadings();

    int activeTotal = 0;
    int pendingCancelTotal = 0;
    int unsyncedPayments = 0;

    final List<EmployeeReceiptItem> items = <EmployeeReceiptItem>[];
    for (final LocalPaymentsQueueData row in rows) {
      final PaymentStatus status = PaymentStatus.fromCode(row.status);
      final SyncStatus syncStatus = SyncStatus.fromCode(row.syncStatus);

      if (status == PaymentStatus.active) {
        activeTotal += row.amountPaid;
      } else if (status == PaymentStatus.pendingCancellation) {
        pendingCancelTotal += row.amountPaid;
      }
      if (syncStatus == SyncStatus.pending) {
        unsyncedPayments++;
      }

      final LocalSubscriber? sub = await db.subscriberDao.getById(row.subscriberId);
      items.add(
        EmployeeReceiptItem(
          clientReceiptUuid: row.clientReceiptUuid,
          localReceiptCode: row.localReceiptCode,
          subscriberId: row.subscriberId,
          subscriberName: sub?.fullName ?? 'مشترك #${row.subscriberId}',
          meterNumber: sub?.meterNumber ?? '-',
          zoneName: sub?.zoneName ?? '',
          amountPaid: row.amountPaid,
          printCount: row.printCount,
          status: status,
          syncStatus: syncStatus,
          collectedAtUtc: row.collectedAtUtc,
        ),
      );
    }

    state = state.copyWith(
      activeCustodyTotal: activeTotal,
      pendingCancellationTotal: pendingCancelTotal,
      unsyncedCount: unsyncedPayments + pendingReadings.length,
      lastSyncAtUtc: session?.lastSyncedServerTimeUtc?.toUtc(),
      receipts: items,
      isLoading: false,
    );
  }

  Future<void> reprintReceipt(EmployeeReceiptItem item) async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final int updatedCount =
        await ref.read(collectionRepositoryProvider).markReceiptReprinted(item.clientReceiptUuid);
    final LocalSessionConfig? session = await db.sessionDao.getSessionConfig();
    final LocalSubscriber? sub = await db.subscriberDao.getById(item.subscriberId);

    final ReceiptData receipt = ReceiptData(
      stationName: session?.stationName ?? 'محطة الكهرباء',
      stationPhone: session?.stationPhone ?? '',
      localReceiptCode: item.localReceiptCode,
      collectedAtUtc: item.collectedAtUtc,
      subscriberName: item.subscriberName,
      meterNumber: item.meterNumber,
      zoneName: item.zoneName,
      previousBalance: (sub?.cachedBalance ?? 0) + item.amountPaid,
      amountPaid: item.amountPaid,
      remainingBalance: sub?.cachedBalance ?? 0,
      collectorFullName: session?.userFullName ?? '',
      printCount: updatedCount,
    );

    final ThermalPrinterService printer = ref.read(thermalPrinterServiceProvider);
    String message = 'تم تحديث عداد الطباعة إلى ${receipt.copyBadge}.';
    if (printer.settings.hasSelectedPrinter) {
      try {
        await printer.printReceipt(receipt);
        message = 'تمت إعادة الطباعة بنجاح ${receipt.copyBadge}.';
      } catch (e) {
        message = e.toString().replaceFirst('Bad state: ', '');
      }
    }

    if (_currentUserId != null) {
      await loadCustody(_currentUserId!);
    }
    state = state.copyWith(statusMessage: message);
  }

  Future<void> requestCancellation({
    required String clientReceiptUuid,
    required String reason,
  }) async {
    if (reason.trim().isEmpty) {
      state = state.copyWith(statusMessage: 'يجب إدخال سبب طلب إلغاء السند.');
      return;
    }

    try {
      await ref.read(appDatabaseProvider).paymentQueueDao.markPendingCancellationLocally(
            clientReceiptUuid,
          );
      ref.read(syncStateVersionProvider.notifier).state++;

      if (_currentUserId != null) {
        await loadCustody(_currentUserId!);
      }
      state = state.copyWith(
        statusMessage: 'تم تسجيل طلب الإلغاء. يبقى المبلغ في عهدتك حتى اعتماد المدير.',
      );
    } catch (e) {
      state = state.copyWith(
        statusMessage: e.toString().replaceFirst('Bad state: ', ''),
      );
    }
  }
}
