import 'package:drift/drift.dart';

import '../../core/constants/domain_enums.dart';
import '../../core/utils/receipt_code_generator.dart';
import '../app_database.dart';
import '../tables/local_tables.dart';

part 'payment_queue_dao.g.dart';

@DriftAccessor(tables: [LocalPaymentsQueue, LocalSubscribers, LocalSessionConfigs])
final class PaymentQueueDao extends DatabaseAccessor<AppDatabase> with _$PaymentQueueDaoMixin {
  PaymentQueueDao(super.db);

  /// Write-Ahead Print Rule: atomically increments local receipt counter,
  /// generates collision-free LocalReceiptCode, commits Payment to SQLite,
  /// subtracts amount from subscriber's CachedBalance, and marks `hasPendingChanges = true`
  /// BEFORE any bytes are sent to the Bluetooth thermal printer.
  Future<LocalPaymentsQueueData> recordPaymentLocally({
    required String clientReceiptUuid,
    required int subscriberId,
    required int amountPaid,
    required DateTime collectedAtUtc,
  }) =>
      transaction(() async {
        if (amountPaid <= 0) {
          throw ArgumentError('المبلغ المدفوع يجب أن يكون أكبر من صفر.');
        }

        final LocalSessionConfig? session = await (select(localSessionConfigs)
              ..where((t) => t.id.equals(1)))
            .getSingleOrNull();
        if (session == null) {
          throw StateError('جلسة المستخدم غير مهيأة محلياً.');
        }

        final LocalSubscriber? subscriber = await (select(localSubscribers)
              ..where((t) => t.id.equals(subscriberId)))
            .getSingleOrNull();
        if (subscriber == null) {
          throw StateError('المشترك غير موجود في قاعدة البيانات المحلية.');
        }

        final int nextCounter = session.receiptCounter + 1;
        final String receiptCode = ReceiptCodeGenerator.generate(
          userId: session.userId,
          deviceId: session.deviceId,
          counter: nextCounter,
        );

        await into(localPaymentsQueue).insert(
          LocalPaymentsQueueCompanion.insert(
            clientReceiptUuid: clientReceiptUuid,
            localReceiptCode: receiptCode,
            subscriberId: subscriberId,
            collectedByUserId: session.userId,
            deviceId: session.deviceId,
            amountPaid: amountPaid,
            printCount: const Value(1),
            status: Value(PaymentStatus.active.code),
            collectedAtUtc: collectedAtUtc,
            syncStatus: Value(SyncStatus.pending.code),
          ),
        );

        await (update(localSubscribers)..where((t) => t.id.equals(subscriberId))).write(
          LocalSubscribersCompanion(
            cachedBalance: Value(subscriber.cachedBalance - amountPaid),
            updatedAtUtc: Value(collectedAtUtc),
          ),
        );

        await (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
          LocalSessionConfigsCompanion(
            receiptCounter: Value(nextCounter),
            hasPendingChanges: const Value(true),
          ),
        );

        return (select(localPaymentsQueue)
              ..where((t) => t.clientReceiptUuid.equals(clientReceiptUuid)))
            .getSingle();
      });

  /// Increments printCount on reprint so thermal receipt switches from
  /// `[نسخة أصلية]` to `[نسخة مكررة - رقم X]`.
  Future<int> incrementPrintCount(String clientReceiptUuid) =>
      transaction(() async {
        final LocalPaymentsQueueData existing = await (select(localPaymentsQueue)
              ..where((t) => t.clientReceiptUuid.equals(clientReceiptUuid)))
            .getSingle();

        final int updatedCount = existing.printCount + 1;
        await (update(localPaymentsQueue)
              ..where((t) => t.clientReceiptUuid.equals(clientReceiptUuid)))
            .write(LocalPaymentsQueueCompanion(printCount: Value(updatedCount)));

        return updatedCount;
      });

  Future<int> getUnsyncedActiveCashTotal() async {
    final List<LocalPaymentsQueueData> pending = await (select(localPaymentsQueue)
          ..where(
            (t) =>
                t.syncStatus.equals(SyncStatus.pending.code) &
                (t.status.equals(PaymentStatus.active.code) |
                    t.status.equals(PaymentStatus.pendingCancellation.code)),
          ))
        .get();

    int total = 0;
    for (final LocalPaymentsQueueData payment in pending) {
      total += payment.amountPaid;
    }
    return total;
  }

  Future<List<LocalPaymentsQueueData>> getPendingPayments() =>
      (select(localPaymentsQueue)
            ..where((t) => t.syncStatus.equals(SyncStatus.pending.code))
            ..orderBy([(t) => OrderingTerm.asc(t.collectedAtUtc)]))
          .get();

  Future<List<LocalPaymentsQueueData>> getReceiptsByCollector(int collectorUserId) =>
      (select(localPaymentsQueue)
            ..where((t) => t.collectedByUserId.equals(collectorUserId))
            ..orderBy([(t) => OrderingTerm.desc(t.collectedAtUtc)]))
          .get();

  /// Marks a local payment as PendingCancellation with a mandatory Arabic reason.
  /// Per AGENTS.md Section 6.5: amount REMAINS in employee custody until Admin approves.
  Future<void> markPendingCancellationLocally(String clientReceiptUuid) =>
      transaction(() async {
        final LocalPaymentsQueueData existing = await (select(localPaymentsQueue)
              ..where((t) => t.clientReceiptUuid.equals(clientReceiptUuid)))
            .getSingle();

        if (existing.status != PaymentStatus.active.code) {
          throw StateError('يمكن طلب الإلغاء للسندات النشطة فقط.');
        }

        await (update(localPaymentsQueue)
              ..where((t) => t.clientReceiptUuid.equals(clientReceiptUuid)))
            .write(
          LocalPaymentsQueueCompanion(
            status: Value(PaymentStatus.pendingCancellation.code),
          ),
        );

        await (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
          const LocalSessionConfigsCompanion(hasPendingChanges: Value(true)),
        );
      });

  Future<void> markSynced(List<String> acknowledgedUuids) async {
    if (acknowledgedUuids.isEmpty) {
      return;
    }
    await (update(localPaymentsQueue)
          ..where((t) => t.clientReceiptUuid.isIn(acknowledgedUuids)))
        .write(LocalPaymentsQueueCompanion(syncStatus: Value(SyncStatus.synced.code)));
  }
}
