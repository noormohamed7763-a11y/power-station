import 'package:drift/drift.dart';

class LocalSessionConfigs extends Table {
  @override
  String get tableName => 'local_session_config';

  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get stationId => integer()();
  TextColumn get stationName => text()();
  TextColumn get stationPhone => text()();
  IntColumn get activeBillingCycleId => integer().nullable()();
  TextColumn get activeCycleName => text().nullable()();
  IntColumn get activeLockedKwhPrice => integer().withDefault(const Constant(0))();
  IntColumn get userId => integer()();
  TextColumn get userFullName => text()();
  IntColumn get userRole => integer()();
  BoolColumn get isUserActive => boolean().withDefault(const Constant(true))();
  TextColumn get deviceId => text()();
  IntColumn get receiptCounter => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPulledAtUtc => dateTime().nullable()();
  DateTimeColumn get lastSyncedServerTimeUtc => dateTime().nullable()();
  IntColumn get lastSyncedMonotonicMs => integer().nullable()();
  IntColumn get disconnectionThreshold => integer().withDefault(const Constant(0))();
  IntColumn get maxOverdueWeeks => integer().withDefault(const Constant(0))();
  IntColumn get maxOfflineCashLimit => integer().nullable()();
  IntColumn get maxOfflineHoursLimit => integer().nullable()();
  BoolColumn get hasPendingChanges => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalSubscriptionPlans extends Table {
  @override
  String get tableName => 'local_subscription_plans';

  IntColumn get id => integer()();
  TextColumn get name => text()();
  IntColumn get planType => integer()();
  IntColumn get customKwhPrice => integer().nullable()();
  IntColumn get fixedWeeklyAmount => integer().nullable()();
  IntColumn get weeklyFixedFee => integer().withDefault(const Constant(0))();
  IntColumn get minimumCharge => integer().withDefault(const Constant(0))();
  IntColumn get discountAmount => integer().withDefault(const Constant(0))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@TableIndex(name: 'idx_subscribers_phone', columns: {#phone})
@TableIndex(name: 'idx_subscribers_previous_phone', columns: {#previousPhone})
@TableIndex(name: 'idx_subscribers_meter', columns: {#meterNumber})
@TableIndex(name: 'idx_subscribers_name', columns: {#normalizedName})
@TableIndex(name: 'idx_subscribers_route', columns: {#zoneId, #routeSequence})
class LocalSubscribers extends Table {
  @override
  String get tableName => 'local_subscribers';

  IntColumn get id => integer()();
  IntColumn get zoneId => integer()();
  TextColumn get zoneName => text().withDefault(const Constant(''))();
  IntColumn get subscriptionPlanId => integer()();
  IntColumn get routeSequence => integer()();
  TextColumn get fullName => text()();
  TextColumn get normalizedName => text()();
  TextColumn get phone => text()();
  TextColumn get previousPhone => text().nullable()();
  DateTimeColumn get phoneUpdatedAtUtc => dateTime().nullable()();
  TextColumn get meterNumber => text()();
  RealColumn get lastMeterReading => real()();
  IntColumn get cachedBalance => integer()();
  IntColumn get serviceStatus => integer()();
  DateTimeColumn get updatedAtUtc => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class LocalReadingsQueue extends Table {
  @override
  String get tableName => 'local_readings_queue';

  TextColumn get clientUuid => text()();
  IntColumn get subscriberId => integer()();
  IntColumn get billingCycleId => integer().nullable()();
  RealColumn get previousReading => real()();
  RealColumn get currentReading => real()();
  RealColumn get consumption => real()();
  IntColumn get readingStatus => integer()();
  IntColumn get estimatedAmount => integer()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get readAtUtc => dateTime()();
  TextColumn get deviceId => text()();
  IntColumn get syncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {clientUuid};
}

class LocalPaymentsQueue extends Table {
  @override
  String get tableName => 'local_payments_queue';

  TextColumn get clientReceiptUuid => text()();
  TextColumn get localReceiptCode => text()();
  IntColumn get subscriberId => integer()();
  IntColumn get collectedByUserId => integer()();
  TextColumn get deviceId => text()();
  IntColumn get amountPaid => integer()();
  IntColumn get printCount => integer().withDefault(const Constant(1))();
  IntColumn get status => integer().withDefault(const Constant(1))();
  DateTimeColumn get collectedAtUtc => dateTime()();
  IntColumn get syncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {clientReceiptUuid};
}

class LocalPhoneUpdatesQueue extends Table {
  @override
  String get tableName => 'local_phone_updates_queue';

  TextColumn get clientUuid => text()();
  IntColumn get subscriberId => integer()();
  TextColumn get oldPhone => text()();
  TextColumn get newPhone => text()();
  TextColumn get reason => text()();
  TextColumn get deviceId => text()();
  DateTimeColumn get changedAtUtc => dateTime()();
  IntColumn get syncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {clientUuid};
}

class LocalMeterReplacementsQueue extends Table {
  @override
  String get tableName => 'local_meter_replacements_queue';

  TextColumn get clientUuid => text()();
  IntColumn get subscriberId => integer()();
  TextColumn get oldMeterNumber => text()();
  TextColumn get newMeterNumber => text()();
  IntColumn get replacementType => integer()();
  RealColumn get oldMeterFinalReading => real()();
  RealColumn get newMeterInitialReading => real()();
  TextColumn get reason => text()();
  TextColumn get deviceId => text()();
  DateTimeColumn get replacedAtUtc => dateTime()();
  IntColumn get syncStatus => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {clientUuid};
}
