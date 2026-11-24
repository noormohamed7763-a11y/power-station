import 'package:drift/drift.dart';

import '../../core/constants/domain_enums.dart';
import '../../core/extensions/yemeni_string_extensions.dart';
import '../app_database.dart';
import '../tables/local_tables.dart';

part 'field_hardening_dao.g.dart';

@DriftAccessor(
  tables: [
    LocalSubscribers,
    LocalSessionConfigs,
    LocalPhoneUpdatesQueue,
    LocalMeterReplacementsQueue,
    LocalReadingsQueue,
  ],
)
final class FieldHardeningDao extends DatabaseAccessor<AppDatabase>
    with _$FieldHardeningDaoMixin {
  FieldHardeningDao(super.db);

  /// Finds existing subscribers sharing the given normalized Yemeni phone locally.
  Future<List<LocalSubscriber>> findSubscribersByPhone(
    String normalizedPhone, {
    int? excludeSubscriberId,
  }) {
    final String clean = normalizedPhone.toYemeniPhone();
    if (clean.isEmpty) {
      return Future<List<LocalSubscriber>>.value(const <LocalSubscriber>[]);
    }

    final query = select(localSubscribers)
      ..where((t) {
        Expression<bool> cond = t.phone.equals(clean);
        if (excludeSubscriberId != null) {
          cond = cond & t.id.isNotValue(excludeSubscriberId);
        }
        return cond;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);

    return query.get();
  }

  Future<bool> existsByMeterNumber(
    String meterNumber, {
    int? excludeSubscriberId,
  }) async {
    final String normalizedMeter = meterNumber.normalizeDigits().trim();
    if (normalizedMeter.isEmpty) {
      return false;
    }

    final query = select(localSubscribers)
      ..where((t) {
        Expression<bool> cond = t.meterNumber.equals(normalizedMeter);
        if (excludeSubscriberId != null) {
          cond = cond & t.id.isNotValue(excludeSubscriberId);
        }
        return cond;
      })
      ..limit(1);

    final LocalSubscriber? existing = await query.getSingleOrNull();
    return existing != null;
  }

  /// Write-Ahead atomic transaction for offline/online subscriber phone updates:
  /// shifts `phone` -> `previousPhone`, updates `phone` & `phoneUpdatedAtUtc`,
  /// queues a `LocalPhoneUpdatesQueue` entry, and flags `hasPendingChanges = true`.
  Future<LocalSubscriber> updateSubscriberPhoneLocally({
    required String clientUuid,
    required int subscriberId,
    required String newPhone,
    required String reason,
    required String deviceId,
    required DateTime changedAtUtc,
  }) =>
      transaction(() async {
        final LocalSubscriber? subscriber = await (select(localSubscribers)
              ..where((t) => t.id.equals(subscriberId)))
            .getSingleOrNull();

        if (subscriber == null) {
          throw StateError('المشترك غير موجود في قاعدة البيانات المحلية.');
        }

        if (!newPhone.isValidYemeniPhone) {
          throw ArgumentError(
            'رقم الهاتف الجديد غير صالح (يجب أن يكون رقماً يمنياً صحيحاً من 9 أرقام).',
          );
        }

        final String trimmedReason = reason.trim();
        if (trimmedReason.isEmpty) {
          throw ArgumentError('يرجى إدخال سبب واضح لتغيير رقم الهاتف.');
        }

        final String normalizedNew = newPhone.toYemeniPhone();
        if (subscriber.phone == normalizedNew) {
          return subscriber;
        }

        final String oldPhone = subscriber.phone;
        final DateTime utcChanged = changedAtUtc.toUtc();

        await into(localPhoneUpdatesQueue).insert(
          LocalPhoneUpdatesQueueCompanion.insert(
            clientUuid: clientUuid,
            subscriberId: subscriberId,
            oldPhone: oldPhone,
            newPhone: normalizedNew,
            reason: trimmedReason,
            deviceId: deviceId,
            changedAtUtc: utcChanged,
            syncStatus: Value(SyncStatus.pending.code),
          ),
        );

        await (update(localSubscribers)..where((t) => t.id.equals(subscriberId))).write(
          LocalSubscribersCompanion(
            previousPhone: oldPhone.isNotEmpty ? Value(oldPhone) : const Value.absent(),
            phone: Value(normalizedNew),
            phoneUpdatedAtUtc: Value(utcChanged),
            updatedAtUtc: Value(utcChanged),
          ),
        );

        await (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
          const LocalSessionConfigsCompanion(hasPendingChanges: Value(true)),
        );

        return (select(localSubscribers)..where((t) => t.id.equals(subscriberId))).getSingle();
      });

  /// Write-Ahead atomic transaction for meter replacement (`BurntOrFaulty`) or
  /// meter rollover (`9999 -> 0000`): updates `meterNumber` & resets `lastMeterReading`
  /// to `newMeterInitialReading` so subsequent readings succeed immediately offline.
  Future<LocalSubscriber> replaceMeterLocally({
    required String clientUuid,
    required int subscriberId,
    required MeterReplacementType replacementType,
    String? newMeterNumber,
    required double oldMeterFinalReading,
    required double newMeterInitialReading,
    required String reason,
    required String deviceId,
    required DateTime replacedAtUtc,
  }) =>
      transaction(() async {
        final LocalSubscriber? subscriber = await (select(localSubscribers)
              ..where((t) => t.id.equals(subscriberId)))
            .getSingleOrNull();

        if (subscriber == null) {
          throw StateError('المشترك غير موجود في قاعدة البيانات المحلية.');
        }

        if (oldMeterFinalReading < 0 || newMeterInitialReading < 0) {
          throw ArgumentError('قراءات العداد لا يمكن أن تكون سالبة.');
        }

        final String trimmedReason = reason.trim();
        if (trimmedReason.isEmpty) {
          throw ArgumentError('يرجى إدخال سبب تبديل أو تصفير العداد.');
        }

        final String candidateNewMeter = (newMeterNumber ?? '').normalizeDigits().trim();
        final String resolvedNewMeter;
        if (replacementType == MeterReplacementType.burntOrFaulty) {
          if (candidateNewMeter.isEmpty) {
            throw ArgumentError('رقم العداد الجديد مطلوب عند تبديل عداد تالف أو محروق.');
          }
          resolvedNewMeter = candidateNewMeter;
        } else {
          resolvedNewMeter =
              candidateNewMeter.isEmpty ? subscriber.meterNumber : candidateNewMeter;
        }

        if (resolvedNewMeter != subscriber.meterNumber) {
          final bool duplicate = await existsByMeterNumber(
            resolvedNewMeter,
            excludeSubscriberId: subscriberId,
          );
          if (duplicate) {
            throw ArgumentError('رقم العداد الجديد مسجل لمشترك آخر في هذه المحطة.');
          }
        }

        final DateTime utcReplaced = replacedAtUtc.toUtc();

        await into(localMeterReplacementsQueue).insert(
          LocalMeterReplacementsQueueCompanion.insert(
            clientUuid: clientUuid,
            subscriberId: subscriberId,
            oldMeterNumber: subscriber.meterNumber,
            newMeterNumber: resolvedNewMeter,
            replacementType: replacementType.code,
            oldMeterFinalReading: oldMeterFinalReading,
            newMeterInitialReading: newMeterInitialReading,
            reason: trimmedReason,
            deviceId: deviceId,
            replacedAtUtc: utcReplaced,
            syncStatus: Value(SyncStatus.pending.code),
          ),
        );

        await (update(localSubscribers)..where((t) => t.id.equals(subscriberId))).write(
          LocalSubscribersCompanion(
            meterNumber: Value(resolvedNewMeter),
            lastMeterReading: Value(newMeterInitialReading),
            updatedAtUtc: Value(utcReplaced),
          ),
        );

        await (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
          const LocalSessionConfigsCompanion(hasPendingChanges: Value(true)),
        );

        return (select(localSubscribers)..where((t) => t.id.equals(subscriberId))).getSingle();
      });

  /// Returns up to the last [limit] local `Normal` consumption values for offline anomaly detection.
  Future<List<double>> getRecentNormalConsumptions(
    int subscriberId, {
    int limit = 4,
  }) async {
    final List<LocalReadingsQueueData> rows = await (select(localReadingsQueue)
          ..where(
            (t) =>
                t.subscriberId.equals(subscriberId) &
                t.readingStatus.equals(ReadingStatus.normal.code),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.readAtUtc)])
          ..limit(limit))
        .get();

    return rows.map((LocalReadingsQueueData r) => r.consumption).toList(growable: false);
  }

  Future<List<LocalPhoneUpdatesQueueData>> getPendingPhoneUpdates() =>
      (select(localPhoneUpdatesQueue)
            ..where((t) => t.syncStatus.equals(SyncStatus.pending.code))
            ..orderBy([(t) => OrderingTerm.asc(t.changedAtUtc)]))
          .get();

  Future<void> markPhoneUpdatesSynced(List<String> uuids) async {
    if (uuids.isEmpty) {
      return;
    }
    await (update(localPhoneUpdatesQueue)..where((t) => t.clientUuid.isIn(uuids))).write(
      LocalPhoneUpdatesQueueCompanion(syncStatus: Value(SyncStatus.synced.code)),
    );
  }

  Future<List<LocalMeterReplacementsQueueData>> getPendingMeterReplacements() =>
      (select(localMeterReplacementsQueue)
            ..where((t) => t.syncStatus.equals(SyncStatus.pending.code))
            ..orderBy([(t) => OrderingTerm.asc(t.replacedAtUtc)]))
          .get();

  Future<void> markMeterReplacementsSynced(List<String> uuids) async {
    if (uuids.isEmpty) {
      return;
    }
    await (update(localMeterReplacementsQueue)..where((t) => t.clientUuid.isIn(uuids))).write(
      LocalMeterReplacementsQueueCompanion(syncStatus: Value(SyncStatus.synced.code)),
    );
  }
}
