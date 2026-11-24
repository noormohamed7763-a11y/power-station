import 'package:drift/drift.dart';

import '../../core/extensions/yemeni_string_extensions.dart';
import '../app_database.dart';
import '../tables/local_tables.dart';

part 'subscriber_dao.g.dart';

final class SubscriberSearchMatch {
  const SubscriberSearchMatch({
    required this.subscriber,
    required this.matchedByPreviousPhone,
  });

  final LocalSubscriber subscriber;
  final bool matchedByPreviousPhone;
}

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

  /// Sub-50ms indexed search by normalized Arabic name, Yemeni phone, previousPhone, or meter number.
  Future<List<LocalSubscriber>> search(String rawQuery, {int limit = 30}) async {
    final List<SubscriberSearchMatch> matches = await searchWithMatches(rawQuery, limit: limit);
    return matches
        .map((SubscriberSearchMatch m) => m.subscriber)
        .toList(growable: false);
  }

  /// Sub-50ms indexed search returning whether each hit matched via `previousPhone`
  /// so UI can display `[تم تحديث الرقم إلى: 77xxxxxxx]`.
  Future<List<SubscriberSearchMatch>> searchWithMatches(
    String rawQuery, {
    int limit = 30,
  }) async {
    final String trimmed = rawQuery.trim();
    if (trimmed.isEmpty) {
      final List<LocalSubscriber> all = await (select(localSubscribers)
            ..orderBy([
              (t) => OrderingTerm.asc(t.zoneId),
              (t) => OrderingTerm.asc(t.routeSequence),
            ])
            ..limit(limit))
          .get();

      return all
          .map(
            (LocalSubscriber s) =>
                SubscriberSearchMatch(subscriber: s, matchedByPreviousPhone: false),
          )
          .toList(growable: false);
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
          condition = condition |
              t.phone.like('$normalizedPhone%') |
              t.previousPhone.like('$normalizedPhone%');
        }
        return condition;
      })
      ..orderBy([
        (t) => OrderingTerm.asc(t.zoneId),
        (t) => OrderingTerm.asc(t.routeSequence),
      ])
      ..limit(limit);

    final List<LocalSubscriber> rows = await query.get();
    return rows.map((LocalSubscriber s) {
      final bool viaPreviousPhone = normalizedPhone.isNotEmpty &&
          !s.phone.startsWith(normalizedPhone) &&
          s.previousPhone != null &&
          s.previousPhone!.startsWith(normalizedPhone);
      return SubscriberSearchMatch(
        subscriber: s,
        matchedByPreviousPhone: viaPreviousPhone,
      );
    }).toList(growable: false);
  }

  /// Instant offline multi-meter phone overlap lookup.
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

  Future<List<LocalSubscriber>> getByZoneRoute(int zoneId) =>
      (select(localSubscribers)
            ..where((t) => t.zoneId.equals(zoneId))
            ..orderBy([(t) => OrderingTerm.asc(t.routeSequence)]))
          .get();
}
