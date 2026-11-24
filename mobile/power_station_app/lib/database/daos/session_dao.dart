import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/local_tables.dart';

part 'session_dao.g.dart';

@DriftAccessor(tables: [LocalSessionConfigs, LocalSubscriptionPlans])
final class SessionDao extends DatabaseAccessor<AppDatabase> with _$SessionDaoMixin {
  SessionDao(super.db);

  Future<LocalSessionConfig?> getSessionConfig() =>
      (select(localSessionConfigs)..where((t) => t.id.equals(1))).getSingleOrNull();

  Future<void> upsertSessionConfig(LocalSessionConfigsCompanion config) =>
      into(localSessionConfigs).insertOnConflictUpdate(config);

  Future<void> setHasPendingChanges(bool hasPending) =>
      (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
        LocalSessionConfigsCompanion(hasPendingChanges: Value(hasPending)),
      );

  Future<void> updateSyncAnchor({
    required DateTime serverTimeUtc,
    required int monotonicMs,
    DateTime? lastPulledAtUtc,
    bool? hasPendingChanges,
  }) =>
      (update(localSessionConfigs)..where((t) => t.id.equals(1))).write(
        LocalSessionConfigsCompanion(
          lastSyncedServerTimeUtc: Value(serverTimeUtc),
          lastSyncedMonotonicMs: Value(monotonicMs),
          lastPulledAtUtc:
              lastPulledAtUtc != null ? Value(lastPulledAtUtc) : const Value.absent(),
          hasPendingChanges:
              hasPendingChanges != null ? Value(hasPendingChanges) : const Value.absent(),
        ),
      );

  Future<void> upsertSubscriptionPlans(List<LocalSubscriptionPlansCompanion> plans) async {
    await batch((Batch b) {
      b.insertAllOnConflictUpdate(localSubscriptionPlans, plans);
    });
  }

  Future<LocalSubscriptionPlan?> getPlanById(int planId) =>
      (select(localSubscriptionPlans)..where((t) => t.id.equals(planId))).getSingleOrNull();

  Future<List<LocalSubscriptionPlan>> getAllPlans() =>
      select(localSubscriptionPlans).get();
}
