// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reading_queue_dao.dart';

// ignore_for_file: type=lint
mixin _$ReadingQueueDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalReadingsQueueTable get localReadingsQueue =>
      attachedDatabase.localReadingsQueue;
  $LocalSubscribersTable get localSubscribers =>
      attachedDatabase.localSubscribers;
  $LocalSessionConfigsTable get localSessionConfigs =>
      attachedDatabase.localSessionConfigs;
  ReadingQueueDaoManager get managers => ReadingQueueDaoManager(this);
}

class ReadingQueueDaoManager {
  final _$ReadingQueueDaoMixin _db;
  ReadingQueueDaoManager(this._db);
  $$LocalReadingsQueueTableTableManager get localReadingsQueue =>
      $$LocalReadingsQueueTableTableManager(
        _db.attachedDatabase,
        _db.localReadingsQueue,
      );
  $$LocalSubscribersTableTableManager get localSubscribers =>
      $$LocalSubscribersTableTableManager(
        _db.attachedDatabase,
        _db.localSubscribers,
      );
  $$LocalSessionConfigsTableTableManager get localSessionConfigs =>
      $$LocalSessionConfigsTableTableManager(
        _db.attachedDatabase,
        _db.localSessionConfigs,
      );
}
