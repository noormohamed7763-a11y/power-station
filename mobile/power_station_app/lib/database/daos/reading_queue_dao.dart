import 'package:drift/drift.dart';

import '../../core/constants/domain_enums.dart';
import '../app_database.dart';
import '../tables/local_tables.dart';

part 'reading_queue_dao.g.dart';

@DriftAccessor(tables: [LocalReadingsQueue, LocalSubscribers, LocalSessionConfigs])
final class ReadingQueueDao extends DatabaseAccessor<AppDatabase> with _$ReadingQueueDaoMixin {
  ReadingQueueDao(super.db);

  /// Write-Ahead atomic transaction: inserts reading into offline queue,
  /// updates subscriber's local LastMeterReading (for Normal readings) & CachedBalance,
  /// and sets `hasPendingChanges = true`.
  Future<LocalReadingsQueueData> recordReadingLocally({
    required String clientUuid,
    required int subscriberId,
    required int? billingCycleId,
    required double currentReading,
    required double consumption,
    required ReadingStatus readingStatus,
    required int estimatedAmount,
    required String deviceId,
    required DateTime readAtUtc,
    String? notes,
  }) =>
      transaction(() async {
        final LocalSubscriber? subscriber = await (select(localSubscribers)
              ..where((t) => t.id.equals(subscriberId)))
            .getSingleOrNull();

        if (subscriber == null) {
          throw StateError('المشترك غير موجود في قاعدة البيانات المحلية.');
        }

        if (readingStatus == ReadingStatus.normal && currentReading < subscriber.lastMeterReading) {
          throw ArgumentError('القراءة الحالية لا يمكن أن تكون أقل من القراءة السابقة.');
        }

        final double effectiveCurrentReading = readingStatus == ReadingStatus.normal
            ? currentReading
            : subscriber.lastMeterReading;

        final entry = LocalReadingsQueueCompanion.insert(
          clientUuid: clientUuid,
          subscriberId: subscriberId,
          billingCycleId: Value(billingCycleId),
          previousReading: subscriber.lastMeterReading,
          currentReading: effectiveCurrentReading,
          consumption: consumption,
          readingStatus: readingStatus.code,
          estimatedAmount: estimatedAmount,
          notes: Value(notes),
          readAtUtc: readAtUtc,
          deviceId: deviceId,
          syncStatus: Value(SyncStatus.pending.code),
        );

        await into(localReadingsQueue).insert(entry);

        await (update(localSubscribers)..where((t) => t.id.equals(subscriberId))).write(
          LocalSubscribersCompanion(
            lastMeterReading: Value(effectiveCurrentReading),
            cachedBalance: Value(subscriber.cachedBalance + estimatedAmount),
            updatedAtUtc: Value(readAtUtc),
          ),
        );

        await (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
          const LocalSessionConfigsCompanion(hasPendingChanges: Value(true)),
        );

        return (select(localReadingsQueue)..where((t) => t.clientUuid.equals(clientUuid)))
            .getSingle();
      });

  Future<List<LocalReadingsQueueData>> getPendingReadings() =>
      (select(localReadingsQueue)
            ..where((t) => t.syncStatus.equals(SyncStatus.pending.code))
            ..orderBy([(t) => OrderingTerm.asc(t.readAtUtc)]))
          .get();

  Future<void> markSynced(List<String> acknowledgedUuids) async {
    if (acknowledgedUuids.isEmpty) {
      return;
    }
    await (update(localReadingsQueue)..where((t) => t.clientUuid.isIn(acknowledgedUuids))).write(
      LocalReadingsQueueCompanion(syncStatus: Value(SyncStatus.synced.code)),
    );
  }
}
