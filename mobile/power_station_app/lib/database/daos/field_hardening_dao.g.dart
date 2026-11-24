// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'field_hardening_dao.dart';

// ignore_for_file: type=lint
mixin _$FieldHardeningDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalSubscribersTable get localSubscribers =>
      attachedDatabase.localSubscribers;
  $LocalSessionConfigsTable get localSessionConfigs =>
      attachedDatabase.localSessionConfigs;
  $LocalPhoneUpdatesQueueTable get localPhoneUpdatesQueue =>
      attachedDatabase.localPhoneUpdatesQueue;
  $LocalMeterReplacementsQueueTable get localMeterReplacementsQueue =>
      attachedDatabase.localMeterReplacementsQueue;
  $LocalReadingsQueueTable get localReadingsQueue =>
      attachedDatabase.localReadingsQueue;
  FieldHardeningDaoManager get managers => FieldHardeningDaoManager(this);
}

class FieldHardeningDaoManager {
  final _$FieldHardeningDaoMixin _db;
  FieldHardeningDaoManager(this._db);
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
  $$LocalPhoneUpdatesQueueTableTableManager get localPhoneUpdatesQueue =>
      $$LocalPhoneUpdatesQueueTableTableManager(
        _db.attachedDatabase,
        _db.localPhoneUpdatesQueue,
      );
  $$LocalMeterReplacementsQueueTableTableManager
  get localMeterReplacementsQueue =>
      $$LocalMeterReplacementsQueueTableTableManager(
        _db.attachedDatabase,
        _db.localMeterReplacementsQueue,
      );
  $$LocalReadingsQueueTableTableManager get localReadingsQueue =>
      $$LocalReadingsQueueTableTableManager(
        _db.attachedDatabase,
        _db.localReadingsQueue,
      );
}
