import 'package:uuid/uuid.dart';

import '../../../database/app_database.dart';
import '../../../sync/offline_guardrail.dart';
import '../../../sync/server_anchored_clock.dart';

final class CollectionRepository {
  CollectionRepository({
    required AppDatabase database,
    required OfflineGuardrail guardrail,
    Uuid? uuid,
  })  : _db = database,
        _guardrail = guardrail,
        _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final OfflineGuardrail _guardrail;
  final Uuid _uuid;

  Future<OfflineGuardrailDecision> evaluateCollectionEligibility({
    int proposedAmount = 0,
  }) async {
    final LocalSessionConfig? session = await _db.sessionDao.getSessionConfig();
    if (session == null) {
      return const OfflineGuardrailDecision(
        canCollectCash: false,
        canReadMeters: true,
        isCashCapExceeded: false,
        isHoursCapExceeded: false,
        isClockTampered: false,
        blockReasonArabic: 'يرجى تسجيل الدخول والمزامنة أولاً.',
      );
    }

    final int unsyncedCash = await _db.paymentQueueDao.getUnsyncedActiveCashTotal();
    final ClockAnchor? anchor =
        session.lastSyncedServerTimeUtc != null && session.lastSyncedMonotonicMs != null
            ? ClockAnchor(
                serverTimeUtc: session.lastSyncedServerTimeUtc!.toUtc(),
                monotonicMs: session.lastSyncedMonotonicMs!,
              )
            : null;

    return _guardrail.evaluate(
      unsyncedCashTotal: unsyncedCash,
      maxOfflineCashLimit: session.maxOfflineCashLimit,
      maxOfflineHoursLimit: session.maxOfflineHoursLimit,
      clockAnchor: anchor,
      proposedNewPaymentAmount: proposedAmount,
    );
  }

  Future<LocalPaymentsQueueData> collectCashOffline({
    required int subscriberId,
    required int amountPaid,
    required DateTime collectedAtUtc,
  }) async {
    final OfflineGuardrailDecision decision =
        await evaluateCollectionEligibility(proposedAmount: amountPaid);

    if (!decision.canCollectCash) {
      throw StateError(
        decision.blockReasonArabic ?? 'التحصيل غير متاح حالياً. يرجى المزامنة.',
      );
    }

    return _db.paymentQueueDao.recordPaymentLocally(
      clientReceiptUuid: _uuid.v4(),
      subscriberId: subscriberId,
      amountPaid: amountPaid,
      collectedAtUtc: collectedAtUtc,
    );
  }

  Future<int> markReceiptReprinted(String clientReceiptUuid) =>
      _db.paymentQueueDao.incrementPrintCount(clientReceiptUuid);
}
