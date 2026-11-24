import 'package:drift/drift.dart';

import '../core/errors/app_result.dart';
import '../core/network/api_client.dart';
import '../database/app_database.dart';
import 'server_anchored_clock.dart';
import 'sync_models.dart';

/// Event-driven silent auto-sync engine:
/// - Makes ZERO network calls when idle (`hasPendingChanges == false` and `force == false`).
/// - Uses exponential backoff (`5s -> 15s -> 45s -> 120s`) on failures without losing queued records.
/// - Runs Push (`POST /api/v1/sync/push` for phoneUpdates, meterReplacements, readings, payments)
///   followed by Delta Pull (`GET /api/v1/sync/pull`).
final class SyncEngine {
  SyncEngine({
    required AppDatabase database,
    required PowerStationApiClient apiClient,
    required MonotonicClock monotonicClock,
  })  : _db = database,
        _apiClient = apiClient,
        _monotonicClock = monotonicClock;

  final AppDatabase _db;
  final PowerStationApiClient _apiClient;
  final MonotonicClock _monotonicClock;

  int _consecutiveFailures = 0;

  int get consecutiveFailures => _consecutiveFailures;

  Future<SyncOutcome> syncIfNeeded({bool force = false}) async {
    final LocalSessionConfig? session = await _db.sessionDao.getSessionConfig();
    if (session == null) {
      return const SyncSkippedIdle();
    }

    if (!force && !session.hasPendingChanges) {
      return const SyncSkippedIdle();
    }

    final bool isHealthy = await _apiClient.checkHealth();
    if (!isHealthy) {
      return _scheduleRetry(
        code: 'OFFLINE',
        message: 'لا يوجد اتصال بالخادم حالياً. سيتم إعادة المحاولة تلقائياً.',
      );
    }

    // 1. Push pending phoneUpdates, meterReplacements, readings, and payments
    final List<LocalReadingsQueueData> pendingReadings =
        await _db.readingQueueDao.getPendingReadings();
    final List<LocalPaymentsQueueData> pendingPayments =
        await _db.paymentQueueDao.getPendingPayments();
    final List<LocalPhoneUpdatesQueueData> pendingPhoneUpdates =
        await _db.fieldHardeningDao.getPendingPhoneUpdates();
    final List<LocalMeterReplacementsQueueData> pendingReplacements =
        await _db.fieldHardeningDao.getPendingMeterReplacements();

    int pushedReadings = 0;
    int pushedPayments = 0;
    int pushedPhoneUpdates = 0;
    int pushedMeterReplacements = 0;
    int stalePhoneUpdates = 0;

    final bool hasAnyOutboxItems = pendingReadings.isNotEmpty ||
        pendingPayments.isNotEmpty ||
        pendingPhoneUpdates.isNotEmpty ||
        pendingReplacements.isNotEmpty;

    if (hasAnyOutboxItems) {
      final Map<String, Object?> pushPayload = <String, Object?>{
        'readings': pendingReadings
            .map(
              (LocalReadingsQueueData r) => <String, Object?>{
                'clientUuid': r.clientUuid,
                'subscriberId': r.subscriberId,
                'billingCycleId': r.billingCycleId,
                'deviceId': r.deviceId,
                'currentReading': r.currentReading,
                'readingStatus': r.readingStatus,
                'estimatedConsumption': r.readingStatus == 3 ? r.consumption : null,
                'notes': r.notes,
                'readAtUtc': r.readAtUtc.toUtc().toIso8601String(),
              },
            )
            .toList(growable: false),
        'payments': pendingPayments
            .map(
              (LocalPaymentsQueueData p) => <String, Object?>{
                'clientReceiptUuid': p.clientReceiptUuid,
                'localReceiptCode': p.localReceiptCode,
                'subscriberId': p.subscriberId,
                'deviceId': p.deviceId,
                'amountPaid': p.amountPaid,
                'printCount': p.printCount,
                'collectedAtUtc': p.collectedAtUtc.toUtc().toIso8601String(),
              },
            )
            .toList(growable: false),
        if (pendingPhoneUpdates.isNotEmpty)
          'phoneUpdates': pendingPhoneUpdates
              .map(
                (LocalPhoneUpdatesQueueData p) => <String, Object?>{
                  'clientUuid': p.clientUuid,
                  'subscriberId': p.subscriberId,
                  'newPhone': p.newPhone,
                  'reason': p.reason,
                  'deviceId': p.deviceId,
                  'changedAtUtc': p.changedAtUtc.toUtc().toIso8601String(),
                },
              )
              .toList(growable: false),
        if (pendingReplacements.isNotEmpty)
          'meterReplacements': pendingReplacements
              .map(
                (LocalMeterReplacementsQueueData m) => <String, Object?>{
                  'clientUuid': m.clientUuid,
                  'subscriberId': m.subscriberId,
                  'replacementType': m.replacementType,
                  'newMeterNumber': m.newMeterNumber,
                  'oldMeterFinalReading': m.oldMeterFinalReading,
                  'newMeterInitialReading': m.newMeterInitialReading,
                  'reason': m.reason,
                  'deviceId': m.deviceId,
                  'replacedAtUtc': m.replacedAtUtc.toUtc().toIso8601String(),
                },
              )
              .toList(growable: false),
      };

      final AppResult<Map<String, Object?>> pushResult = await _apiClient.pushSync(pushPayload);
      if (pushResult is AppFailure<Map<String, Object?>>) {
        return _scheduleRetry(code: pushResult.code, message: pushResult.message);
      }

      final Map<String, Object?> pushData = (pushResult as AppSuccess<Map<String, Object?>>).data;
      final List<String> ackReadings = _readStringList(pushData['acknowledgedReadingUuids']);
      final List<String> ackPayments = _readStringList(pushData['acknowledgedPaymentUuids']);
      final List<String> ackPhoneUpdates =
          _readStringList(pushData['acknowledgedPhoneUpdateUuids']);
      final List<String> stalePhoneUuids = _readStringList(pushData['stalePhoneUpdateUuids']);
      final List<String> ackReplacements =
          _readStringList(pushData['acknowledgedMeterReplacementUuids']);

      final List<String> allHandledPhones = <String>{
        ...ackPhoneUpdates,
        ...stalePhoneUuids,
      }.toList(growable: false);

      await _db.readingQueueDao.markSynced(ackReadings);
      await _db.paymentQueueDao.markSynced(ackPayments);
      await _db.fieldHardeningDao.markPhoneUpdatesSynced(allHandledPhones);
      await _db.fieldHardeningDao.markMeterReplacementsSynced(ackReplacements);

      pushedReadings = ackReadings.length;
      pushedPayments = ackPayments.length;
      pushedPhoneUpdates = allHandledPhones.length;
      pushedMeterReplacements = ackReplacements.length;
      stalePhoneUpdates = stalePhoneUuids.length;
    }

    // 2. Delta Pull updated subscribers, plans, active cycle, and station settings.
    // If a stale LWW phone update occurred, force a full subscriber pull (`sinceUtc: null`)
    // so the authoritative server phone overwrites the rejected local phone immediately.
    final DateTime? effectiveSinceUtc = stalePhoneUpdates > 0 ? null : session.lastPulledAtUtc;
    final AppResult<Map<String, Object?>> pullResult =
        await _apiClient.pullSync(sinceUtc: effectiveSinceUtc);
    if (pullResult is AppFailure<Map<String, Object?>>) {
      return _scheduleRetry(code: pullResult.code, message: pullResult.message);
    }

    final AppSuccess<Map<String, Object?>> pullSuccess =
        pullResult as AppSuccess<Map<String, Object?>>;
    final Map<String, Object?> pullData = pullSuccess.data;

    final DateTime serverTimeUtc =
        _parseDateTime(pullData['serverTimeUtc']) ??
        pullSuccess.serverTimeUtc ??
        _monotonicClock.wallClockUtc;

    final int pulledSubscribers = await _applyPullDelta(session, pullData, serverTimeUtc);

    _consecutiveFailures = 0;

    return SyncSucceeded(
      pushedReadingsCount: pushedReadings,
      pushedPaymentsCount: pushedPayments,
      pushedPhoneUpdatesCount: pushedPhoneUpdates,
      pushedMeterReplacementsCount: pushedMeterReplacements,
      stalePhoneUpdatesCount: stalePhoneUpdates,
      pulledSubscribersCount: pulledSubscribers,
      serverTimeUtc: serverTimeUtc,
    );
  }

  Future<int> _applyPullDelta(
    LocalSessionConfig currentSession,
    Map<String, Object?> data,
    DateTime serverTimeUtc,
  ) async {
    final Map<int, String> zoneNames = <int, String>{};
    final Object? rawZones = data['zones'];
    if (rawZones is List<Object?>) {
      for (final Object? item in rawZones) {
        if (item is Map<String, Object?>) {
          final int? id = _asInt(item['id']);
          final String? name = item['name'] as String?;
          if (id != null && name != null) {
            zoneNames[id] = name;
          }
        }
      }
    }

    final List<LocalSubscriptionPlansCompanion> planCompanions =
        <LocalSubscriptionPlansCompanion>[];
    final Object? rawPlans = data['subscriptionPlans'];
    if (rawPlans is List<Object?>) {
      for (final Object? item in rawPlans) {
        if (item is Map<String, Object?>) {
          planCompanions.add(
            LocalSubscriptionPlansCompanion.insert(
              id: Value(_asInt(item['id']) ?? 0),
              name: (item['name'] as String?) ?? '',
              planType: _asInt(item['planType']) ?? 1,
              customKwhPrice: Value(_asInt(item['customKwhPrice'])),
              fixedWeeklyAmount: Value(_asInt(item['fixedWeeklyAmount'])),
              weeklyFixedFee: Value(_asInt(item['weeklyFixedFee']) ?? 0),
              minimumCharge: Value(_asInt(item['minimumCharge']) ?? 0),
              discountAmount: Value(_asInt(item['discountAmount']) ?? 0),
              isDefault: Value(item['isDefault'] == true),
              isActive: Value(item['isActive'] != false),
            ),
          );
        }
      }
    }

    final List<LocalSubscribersCompanion> subscriberCompanions = <LocalSubscribersCompanion>[];
    final Object? rawSubscribers = data['subscribers'];
    if (rawSubscribers is List<Object?>) {
      for (final Object? item in rawSubscribers) {
        if (item is Map<String, Object?>) {
          final int zoneId = _asInt(item['zoneId']) ?? 0;
          subscriberCompanions.add(
            LocalSubscribersCompanion.insert(
              id: Value(_asInt(item['id']) ?? 0),
              zoneId: zoneId,
              zoneName: Value(zoneNames[zoneId] ?? ''),
              subscriptionPlanId: _asInt(item['subscriptionPlanId']) ?? 1,
              routeSequence: _asInt(item['routeSequence']) ?? 0,
              fullName: (item['fullName'] as String?) ?? '',
              normalizedName: (item['normalizedName'] as String?) ?? '',
              phone: (item['phone'] as String?) ?? '',
              previousPhone: Value(item['previousPhone'] as String?),
              phoneUpdatedAtUtc: Value(_parseDateTime(item['phoneUpdatedAtUtc'])),
              meterNumber: (item['meterNumber'] as String?) ?? '',
              lastMeterReading: _asDouble(item['lastMeterReading']) ?? 0,
              cachedBalance: _asInt(item['cachedBalance']) ?? 0,
              serviceStatus: _asInt(item['serviceStatus']) ?? 1,
              updatedAtUtc: _parseDateTime(item['updatedAtUtc']) ?? serverTimeUtc,
            ),
          );
        }
      }
    }

    final Map<String, Object?>? stationJson = data['station'] as Map<String, Object?>?;
    final Map<String, Object?>? cycleJson = data['activeBillingCycle'] as Map<String, Object?>?;

    final List<LocalReadingsQueueData> remainingReadings =
        await _db.readingQueueDao.getPendingReadings();
    final List<LocalPaymentsQueueData> remainingPayments =
        await _db.paymentQueueDao.getPendingPayments();
    final List<LocalPhoneUpdatesQueueData> remainingPhoneUpdates =
        await _db.fieldHardeningDao.getPendingPhoneUpdates();
    final List<LocalMeterReplacementsQueueData> remainingReplacements =
        await _db.fieldHardeningDao.getPendingMeterReplacements();

    final bool stillHasPending = remainingReadings.isNotEmpty ||
        remainingPayments.isNotEmpty ||
        remainingPhoneUpdates.isNotEmpty ||
        remainingReplacements.isNotEmpty;

    await _db.transaction(() async {
      if (planCompanions.isNotEmpty) {
        await _db.sessionDao.upsertSubscriptionPlans(planCompanions);
      }
      if (subscriberCompanions.isNotEmpty) {
        await _db.subscriberDao.upsertSubscribers(subscriberCompanions);
      }

      await _db.sessionDao.upsertSessionConfig(
        LocalSessionConfigsCompanion(
          id: const Value(1),
          stationId: Value(_asInt(stationJson?['stationId']) ?? currentSession.stationId),
          stationName: Value((stationJson?['name'] as String?) ?? currentSession.stationName),
          stationPhone: Value((stationJson?['phone'] as String?) ?? currentSession.stationPhone),
          activeBillingCycleId: Value(_asInt(cycleJson?['id'])),
          activeCycleName: Value(cycleJson?['cycleName'] as String?),
          activeLockedKwhPrice: Value(
            _asInt(cycleJson?['lockedKwhPrice']) ?? currentSession.activeLockedKwhPrice,
          ),
          userId: Value(currentSession.userId),
          userFullName: Value(currentSession.userFullName),
          userRole: Value(currentSession.userRole),
          isUserActive: Value(currentSession.isUserActive),
          deviceId: Value(currentSession.deviceId),
          receiptCounter: Value(currentSession.receiptCounter),
          lastPulledAtUtc: Value(serverTimeUtc),
          lastSyncedServerTimeUtc: Value(serverTimeUtc),
          lastSyncedMonotonicMs: Value(_monotonicClock.elapsedMilliseconds),
          disconnectionThreshold: Value(
            _asInt(stationJson?['disconnectionThreshold']) ??
                currentSession.disconnectionThreshold,
          ),
          maxOverdueWeeks: Value(
            _asInt(stationJson?['maxOverdueWeeks']) ?? currentSession.maxOverdueWeeks,
          ),
          maxOfflineCashLimit: Value(
            stationJson != null
                ? _asInt(stationJson['maxOfflineCashLimit'])
                : currentSession.maxOfflineCashLimit,
          ),
          maxOfflineHoursLimit: Value(
            stationJson != null
                ? _asInt(stationJson['maxOfflineHoursLimit'])
                : currentSession.maxOfflineHoursLimit,
          ),
          hasPendingChanges: Value(stillHasPending),
        ),
      );
    });

    return subscriberCompanions.length;
  }

  SyncFailedRetryScheduled _scheduleRetry({
    required String code,
    required String message,
  }) {
    _consecutiveFailures++;
    return SyncFailedRetryScheduled(
      failureCount: _consecutiveFailures,
      nextRetryDelay: SyncBackoffSchedule.delayForAttempt(_consecutiveFailures),
      errorCode: code,
      errorMessage: message,
    );
  }

  static List<String> _readStringList(Object? raw) {
    if (raw is! List<Object?>) {
      return const <String>[];
    }
    return raw.whereType<String>().toList(growable: false);
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static double? _asDouble(Object? raw) => raw is num ? raw.toDouble() : null;

  static DateTime? _parseDateTime(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
}
