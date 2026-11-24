import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/tariff/local_anomaly_detector.dart';
import '../../../core/tariff/local_tariff_engine.dart';
import '../../../database/app_database.dart';

final class ZoneOption {
  const ZoneOption({required this.id, required this.name});

  final int id;
  final String name;
}

final class FieldReadingState {
  FieldReadingState({
    List<ZoneOption> zones = const <ZoneOption>[],
    this.selectedZoneId,
    List<LocalSubscriber> subscribers = const <LocalSubscriber>[],
    Set<int> readSubscriberIds = const <int>{},
    this.unreadOnly = false,
    this.lockedKwhPrice = 0,
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  })  : zones = UnmodifiableListView<ZoneOption>(zones),
        subscribers = UnmodifiableListView<LocalSubscriber>(subscribers),
        readSubscriberIds = UnmodifiableSetView<int>(readSubscriberIds);

  final UnmodifiableListView<ZoneOption> zones;
  final int? selectedZoneId;
  final UnmodifiableListView<LocalSubscriber> subscribers;
  final UnmodifiableSetView<int> readSubscriberIds;
  final bool unreadOnly;
  final int lockedKwhPrice;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  List<LocalSubscriber> get visibleSubscribers => unreadOnly
      ? subscribers.where((LocalSubscriber s) => !readSubscriberIds.contains(s.id)).toList()
      : subscribers.toList(growable: false);

  int get readCount =>
      subscribers.where((LocalSubscriber s) => readSubscriberIds.contains(s.id)).length;

  FieldReadingState copyWith({
    List<ZoneOption>? zones,
    int? selectedZoneId,
    List<LocalSubscriber>? subscribers,
    Set<int>? readSubscriberIds,
    bool? unreadOnly,
    int? lockedKwhPrice,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) =>
      FieldReadingState(
        zones: zones ?? this.zones,
        selectedZoneId: selectedZoneId ?? this.selectedZoneId,
        subscribers: subscribers ?? this.subscribers,
        readSubscriberIds: readSubscriberIds ?? this.readSubscriberIds,
        unreadOnly: unreadOnly ?? this.unreadOnly,
        lockedKwhPrice: lockedKwhPrice ?? this.lockedKwhPrice,
        isLoading: isLoading ?? this.isLoading,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final NotifierProvider<FieldReadingController, FieldReadingState> fieldReadingControllerProvider =
    NotifierProvider<FieldReadingController, FieldReadingState>(FieldReadingController.new);

final class FieldReadingController extends Notifier<FieldReadingState> {
  @override
  FieldReadingState build() => FieldReadingState();

  Future<void> loadRoutes({int? zoneId}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final AppDatabase db = ref.read(appDatabaseProvider);
    final LocalSessionConfig? session = await db.sessionDao.getSessionConfig();
    final List<LocalSubscriber> allSubscribers =
        await db.subscriberDao.search('', limit: 5000);

    final Map<int, String> zoneMap = <int, String>{};
    for (final LocalSubscriber sub in allSubscribers) {
      zoneMap.putIfAbsent(
        sub.zoneId,
        () => sub.zoneName.isNotEmpty ? sub.zoneName : 'منطقة ${sub.zoneId}',
      );
    }

    final List<ZoneOption> zones = zoneMap.entries
        .map((MapEntry<int, String> e) => ZoneOption(id: e.key, name: e.value))
        .toList(growable: false);

    final int? effectiveZoneId =
        zoneId ?? state.selectedZoneId ?? (zones.isNotEmpty ? zones.first.id : null);

    final List<LocalSubscriber> routeSubscribers = effectiveZoneId == null
        ? const <LocalSubscriber>[]
        : await db.subscriberDao.getByZoneRoute(effectiveZoneId);

    final List<LocalReadingsQueueData> pendingReadings =
        await db.readingQueueDao.getPendingReadings();
    final Set<int> readIds = pendingReadings.map((LocalReadingsQueueData r) => r.subscriberId).toSet();

    state = state.copyWith(
      zones: zones,
      selectedZoneId: effectiveZoneId,
      subscribers: routeSubscribers,
      readSubscriberIds: readIds,
      lockedKwhPrice: session?.activeLockedKwhPrice ?? 0,
      isLoading: false,
    );
  }

  void setUnreadOnly(bool unreadOnly) {
    state = state.copyWith(unreadOnly: unreadOnly);
  }

  Future<LocalAnomalyEvaluation> evaluateAnomaly({
    required LocalSubscriber subscriber,
    required double currentReading,
    required ReadingStatus status,
  }) async {
    if (status != ReadingStatus.normal || currentReading < subscriber.lastMeterReading) {
      return const LocalAnomalyEvaluation(type: ReadingAnomalyType.none);
    }

    final List<double> recent = await ref
        .read(fieldReadingRepositoryProvider)
        .getRecentNormalConsumptions(subscriber.id, limit: 4);

    return ref.read(localAnomalyDetectorProvider).evaluate(
          consumption: currentReading - subscriber.lastMeterReading,
          recentNormalConsumptions: recent,
        );
  }

  Future<LocalSubscriber?> replaceMeter({
    required int subscriberId,
    required MeterReplacementType replacementType,
    String? newMeterNumber,
    required double oldMeterFinalReading,
    required double newMeterInitialReading,
    required String reason,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final DateTime nowUtc = ref.read(monotonicClockProvider).wallClockUtc;
      final LocalSubscriber updated =
          await ref.read(fieldReadingRepositoryProvider).replaceMeterOffline(
                subscriberId: subscriberId,
                replacementType: replacementType,
                newMeterNumber: newMeterNumber,
                oldMeterFinalReading: oldMeterFinalReading,
                newMeterInitialReading: newMeterInitialReading,
                reason: reason,
                replacedAtUtc: nowUtc,
              );

      ref.read(syncStateVersionProvider.notifier).state++;
      await loadRoutes(zoneId: state.selectedZoneId);
      state = state.copyWith(isSubmitting: false);
      return updated;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _cleanExceptionMessage(e),
      );
      rethrow;
    }
  }

  Future<LocalTariffResult> previewBill({
    required LocalSubscriber subscriber,
    required double currentReading,
    required ReadingStatus status,
    double? estimatedConsumption,
  }) async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final LocalSubscriptionPlan? planRow =
        await db.sessionDao.getPlanById(subscriber.subscriptionPlanId);

    final double consumption = switch (status) {
      ReadingStatus.normal =>
        currentReading >= subscriber.lastMeterReading ? currentReading - subscriber.lastMeterReading : 0,
      ReadingStatus.closedHouse => 0,
      ReadingStatus.faultyMeter => estimatedConsumption ?? 0,
    };

    final LocalTariffPlan plan = planRow != null
        ? LocalTariffPlan(
            id: planRow.id,
            name: planRow.name,
            planType: SubscriptionPlanType.fromCode(planRow.planType),
            customKwhPrice: planRow.customKwhPrice,
            fixedWeeklyAmount: planRow.fixedWeeklyAmount,
            weeklyFixedFee: planRow.weeklyFixedFee,
            minimumCharge: planRow.minimumCharge,
            discountAmount: planRow.discountAmount,
          )
        : const LocalTariffPlan(
            id: 0,
            name: 'التعرفة الموحدة',
            planType: SubscriptionPlanType.standardUnifiedKwh,
          );

    return ref.read(localTariffEngineProvider).calculate(
          LocalTariffInput(
            plan: plan,
            cycleLockedKwhPrice: state.lockedKwhPrice,
            consumption: consumption,
            readingStatus: status,
          ),
        );
  }

  /// Records a reading locally via Write-Ahead Drift transaction.
  /// Per AGENTS.md Section 6.5 & 12: ALWAYS unlocked even when offline cash/hours caps are exceeded.
  Future<LocalReadingsQueueData?> submitReading({
    required LocalSubscriber subscriber,
    required double currentReading,
    required ReadingStatus status,
    double? estimatedConsumption,
    String? notes,
  }) async {
    if (status == ReadingStatus.normal && currentReading < subscriber.lastMeterReading) {
      state = state.copyWith(
        errorMessage: 'القراءة الحالية لا يمكن أن تكون أقل من القراءة السابقة.',
      );
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      final DateTime nowUtc = ref.read(monotonicClockProvider).wallClockUtc;
      final LocalReadingsQueueData saved =
          await ref.read(fieldReadingRepositoryProvider).submitReadingOffline(
                subscriberId: subscriber.id,
                currentReading: currentReading,
                readingStatus: status,
                readAtUtc: nowUtc,
                estimatedConsumption: estimatedConsumption,
                notes: notes,
              );

      ref.read(syncStateVersionProvider.notifier).state++;
      await loadRoutes(zoneId: state.selectedZoneId);
      state = state.copyWith(isSubmitting: false);
      return saved;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: _cleanExceptionMessage(e),
      );
      return null;
    }
  }

  static String _cleanExceptionMessage(Object e) => e
      .toString()
      .replaceFirst('Bad state: ', '')
      .replaceFirst('Invalid argument(s): ', '');
}
