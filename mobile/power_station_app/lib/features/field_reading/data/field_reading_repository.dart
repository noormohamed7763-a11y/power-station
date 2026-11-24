import 'package:uuid/uuid.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/tariff/local_tariff_engine.dart';
import '../../../database/app_database.dart';

final class FieldReadingRepository {
  FieldReadingRepository({
    required AppDatabase database,
    LocalTariffEngine? tariffEngine,
    Uuid? uuid,
  })  : _db = database,
        _tariffEngine = tariffEngine ?? const LocalTariffEngine(),
        _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final LocalTariffEngine _tariffEngine;
  final Uuid _uuid;

  Future<LocalReadingsQueueData> submitReadingOffline({
    required int subscriberId,
    required double currentReading,
    required ReadingStatus readingStatus,
    required DateTime readAtUtc,
    double? estimatedConsumption,
    String? notes,
  }) async {
    final LocalSessionConfig? session = await _db.sessionDao.getSessionConfig();
    if (session == null) {
      throw StateError('جلسة المستخدم غير مهيأة محلياً.');
    }

    final LocalSubscriber? subscriber = await _db.subscriberDao.getById(subscriberId);
    if (subscriber == null) {
      throw StateError('المشترك غير موجود في قاعدة البيانات المحلية.');
    }

    final LocalSubscriptionPlan? planRow =
        await _db.sessionDao.getPlanById(subscriber.subscriptionPlanId);
    if (planRow == null) {
      throw StateError('خطة الاشتراك غير متوفرة محلياً.');
    }

    final double consumption = switch (readingStatus) {
      ReadingStatus.normal => currentReading - subscriber.lastMeterReading,
      ReadingStatus.closedHouse => 0,
      ReadingStatus.faultyMeter => estimatedConsumption ?? 0,
    };

    final LocalTariffResult tariff = _tariffEngine.calculate(
      LocalTariffInput(
        plan: LocalTariffPlan(
          id: planRow.id,
          name: planRow.name,
          planType: SubscriptionPlanType.fromCode(planRow.planType),
          customKwhPrice: planRow.customKwhPrice,
          fixedWeeklyAmount: planRow.fixedWeeklyAmount,
          weeklyFixedFee: planRow.weeklyFixedFee,
          minimumCharge: planRow.minimumCharge,
          discountAmount: planRow.discountAmount,
        ),
        cycleLockedKwhPrice: session.activeLockedKwhPrice,
        consumption: consumption,
        readingStatus: readingStatus,
      ),
    );

    return _db.readingQueueDao.recordReadingLocally(
      clientUuid: _uuid.v4(),
      subscriberId: subscriberId,
      billingCycleId: session.activeBillingCycleId,
      currentReading: currentReading,
      consumption: consumption,
      readingStatus: readingStatus,
      estimatedAmount: tariff.totalInvoiceAmount,
      deviceId: session.deviceId,
      readAtUtc: readAtUtc,
      notes: notes,
    );
  }
}
