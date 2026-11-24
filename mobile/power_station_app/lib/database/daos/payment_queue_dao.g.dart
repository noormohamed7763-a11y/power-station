// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payment_queue_dao.dart';

// ignore_for_file: type=lint
mixin _$PaymentQueueDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocalPaymentsQueueTable get localPaymentsQueue =>
      attachedDatabase.localPaymentsQueue;
  $LocalSubscribersTable get localSubscribers =>
      attachedDatabase.localSubscribers;
  $LocalSessionConfigsTable get localSessionConfigs =>
      attachedDatabase.localSessionConfigs;
  PaymentQueueDaoManager get managers => PaymentQueueDaoManager(this);
}

class PaymentQueueDaoManager {
  final _$PaymentQueueDaoMixin _db;
  PaymentQueueDaoManager(this._db);
  $$LocalPaymentsQueueTableTableManager get localPaymentsQueue =>
      $$LocalPaymentsQueueTableTableManager(
        _db.attachedDatabase,
        _db.localPaymentsQueue,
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
