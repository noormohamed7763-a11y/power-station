import 'package:drift/drift.dart';

import 'daos/field_hardening_dao.dart';
import 'daos/payment_queue_dao.dart';
import 'daos/reading_queue_dao.dart';
import 'daos/session_dao.dart';
import 'daos/subscriber_dao.dart';
import 'tables/local_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    LocalSessionConfigs,
    LocalSubscriptionPlans,
    LocalSubscribers,
    LocalReadingsQueue,
    LocalPaymentsQueue,
    LocalPhoneUpdatesQueue,
    LocalMeterReplacementsQueue,
  ],
  daos: [
    SessionDao,
    SubscriberDao,
    ReadingQueueDao,
    PaymentQueueDao,
    FieldHardeningDao,
  ],
)
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) => m.createAll(),
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(localSubscribers, localSubscribers.previousPhone);
            await m.addColumn(localSubscribers, localSubscribers.phoneUpdatedAtUtc);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_subscribers_previous_phone '
              'ON local_subscribers (previous_phone);',
            );
            await m.createTable(localPhoneUpdatesQueue);
            await m.createTable(localMeterReplacementsQueue);
          }
        },
      );
}
