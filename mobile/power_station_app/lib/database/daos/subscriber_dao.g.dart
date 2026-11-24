// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subscriber_dao.dart';

// ignore_for_file: type=lint
mixin _$SubscriberDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalSubscribersTable get localSubscribers =>
      attachedDatabase.localSubscribers;
  SubscriberDaoManager get managers => SubscriberDaoManager(this);
}

class SubscriberDaoManager {
  final _$SubscriberDaoMixin _db;
  SubscriberDaoManager(this._db);
  $$LocalSubscribersTableTableManager get localSubscribers =>
      $$LocalSubscribersTableTableManager(
        _db.attachedDatabase,
        _db.localSubscribers,
      );
}
