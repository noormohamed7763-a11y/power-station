import 'package:drift/drift.dart';

import '../../core/extensions/yemeni_string_extensions.dart';
import '../app_database.dart';
import '../tables/local_tables.dart';

part 'subscriber_dao.g.dart';

@DriftAccessor(tables: [LocalSubscribers])
final class SubscriberDao extends DatabaseAccessor<AppDatabase> with _$SubscriberDaoMixin {
  SubscriberDao(super.db);

  Future<void> upsertSubscribers(List<LocalSubscribersCompanion> subscribers) async {
    if (subscribers.isEmpty) {
      return;
    }
    await batch((Batch b) {
      b.insertAllOnConflictUpdate(localSubscribers, subscribers);
    });
  }

  Future<LocalSubscriber?> getById(int subscriberId) =>
      (select(localSubscribers)..where((t) => t.id.equals(subscriberId))).getSingleOrNull();

  /// Sub-50ms indexed search by normalized Arabic name, Yemeni phone, or meter number.
  Future<List<LocalSubscriber>> search(String rawQuery, {int limit = 30}) async {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      return (select(localSubscribers)
            ..orderBy([
              (t) => OrderingTerm.asc(t.zoneId),
              (t) => OrderingTerm.asc(t.routeSequence),
            ])
            ..limit(limit))
          .get();
    }

    final String normalizedArabic = trimmed.normalizeArabic();
    final String normalizedDigits = trimmed.normalizeDigits();
    final String normalizedPhone = trimmed.toYemeniPhone();

    final query = select(localSubscribers)
      ..where((t) {
        Expression<bool> condition =
            t.normalizedName.like('$normalizedArabic%') |
            t.normalizedName.like('% $normalizedArabic%') |
            t.meterNumber.like('$normalizedDigits%');

        if (normalizedPhone.isNotEmpty) {
          condition = condition | t.phone.like('$normalizedPhone%');
        }
        return condition;
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.zoneId),
        (t) => OrderingTerm.asc(t.routeSequence),
      ])
      ..limit(limit);

    return query.get();
  }

  Future<List<LocalSubscriber>> getByZoneRoute(int zoneId) =>
      (select(localSubscribers)
            ..where((t) => t.zoneId.equals(zoneId))
            ..orderBy([(t) => OrderingTerm.asc(t.routeSequence)]))
          .get();
}
