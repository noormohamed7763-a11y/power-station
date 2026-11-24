import 'package:drift/drift.dart';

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
  ],
  daos: [
    SessionDao,
    SubscriberDao,
    ReadingQueueDao,
    PaymentQueueDao,
  ],
)
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
