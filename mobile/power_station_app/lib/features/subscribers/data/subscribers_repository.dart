import 'dart:collection';

import '../../../database/app_database.dart';

final class SubscribersRepository {
  const SubscribersRepository(this._db);

  final AppDatabase _db;

  Future<UnmodifiableListView<LocalSubscriber>> search(String query, {int limit = 30}) async {
    final List<LocalSubscriber> rows = await _db.subscriberDao.search(query, limit: limit);
    return UnmodifiableListView<LocalSubscriber>(rows);
  }

  Future<UnmodifiableListView<LocalSubscriber>> getZoneRoute(int zoneId) async {
    final List<LocalSubscriber> rows = await _db.subscriberDao.getByZoneRoute(zoneId);
    return UnmodifiableListView<LocalSubscriber>(rows);
  }

  Future<LocalSubscriber?> getById(int subscriberId) =>
      _db.subscriberDao.getById(subscriberId);
}
