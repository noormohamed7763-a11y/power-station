import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/printing/receipt_data.dart';
import '../../../core/printing/thermal_printer_service.dart';
import '../../../core/providers/app_providers.dart';
import '../../../database/app_database.dart';
import '../../../database/daos/subscriber_dao.dart';
import '../../../sync/offline_guardrail.dart';
import '../../../sync/server_anchored_clock.dart';
import '../data/collection_repository.dart';

final class StreetReadingSnapshot {
  const StreetReadingSnapshot({
    required this.previousReading,
    required this.currentReading,
    required this.consumption,
  });

  final double previousReading;
  final double currentReading;
  final double consumption;
}

final class CollectionState {
  CollectionState({
    List<LocalSubscriber> results = const <LocalSubscriber>[],
    Set<int> matchedByPreviousPhoneIds = const <int>{},
    this.query = '',
    this.selectedSubscriber,
    this.selectedPlanName = '',
    this.guardrailDecision = const OfflineGuardrailDecision(
      canCollectCash: true,
      canReadMeters: true,
      isCashCapExceeded: false,
      isHoursCapExceeded: false,
      isClockTampered: false,
    ),
    this.isLoading = false,
    this.isSubmitting = false,
    this.lastReceipt,
    this.lastPaymentUuid,
    this.errorMessage,
    this.printWarningMessage,
    this.pendingReadingSnapshot,
  })  : results = UnmodifiableListView<LocalSubscriber>(results),
        matchedByPreviousPhoneIds = UnmodifiableSetView<int>(matchedByPreviousPhoneIds);

  final UnmodifiableListView<LocalSubscriber> results;
  final UnmodifiableSetView<int> matchedByPreviousPhoneIds;
  final String query;
  final LocalSubscriber? selectedSubscriber;
  final String selectedPlanName;
  final OfflineGuardrailDecision guardrailDecision;
  final bool isLoading;
  final bool isSubmitting;
  final ReceiptData? lastReceipt;
  final String? lastPaymentUuid;
  final String? errorMessage;
  final String? printWarningMessage;
  final StreetReadingSnapshot? pendingReadingSnapshot;

  CollectionState copyWith({
    List<LocalSubscriber>? results,
    Set<int>? matchedByPreviousPhoneIds,
    String? query,
    LocalSubscriber? selectedSubscriber,
    bool clearSelected = false,
    String? selectedPlanName,
    OfflineGuardrailDecision? guardrailDecision,
    bool? isLoading,
    bool? isSubmitting,
    ReceiptData? lastReceipt,
    bool clearLastReceipt = false,
    String? lastPaymentUuid,
    String? errorMessage,
    bool clearError = false,
    String? printWarningMessage,
    bool clearPrintWarning = false,
    StreetReadingSnapshot? pendingReadingSnapshot,
    bool clearReadingSnapshot = false,
  }) =>
      CollectionState(
        results: results ?? this.results,
        matchedByPreviousPhoneIds:
            matchedByPreviousPhoneIds ?? this.matchedByPreviousPhoneIds,
        query: query ?? this.query,
        selectedSubscriber: clearSelected ? null : (selectedSubscriber ?? this.selectedSubscriber),
        selectedPlanName: selectedPlanName ?? this.selectedPlanName,
        guardrailDecision: guardrailDecision ?? this.guardrailDecision,
        isLoading: isLoading ?? this.isLoading,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        lastReceipt: clearLastReceipt ? null : (lastReceipt ?? this.lastReceipt),
        lastPaymentUuid: clearLastReceipt ? null : (lastPaymentUuid ?? this.lastPaymentUuid),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        printWarningMessage:
            clearPrintWarning ? null : (printWarningMessage ?? this.printWarningMessage),
        pendingReadingSnapshot: clearReadingSnapshot
            ? null
            : (pendingReadingSnapshot ?? this.pendingReadingSnapshot),
      );
}

final NotifierProvider<CollectionController, CollectionState> collectionControllerProvider =
    NotifierProvider<CollectionController, CollectionState>(CollectionController.new);

final class CollectionController extends Notifier<CollectionState> {
  @override
  CollectionState build() => CollectionState();

  Future<void> initialize() async {
    await search('');
  }

  void clearSelection() {
    state = state.copyWith(clearSelected: true, clearLastReceipt: true);
  }

  Future<void> search(String query) async {
    state = state.copyWith(query: query, isLoading: true, clearError: true);
    final List<SubscriberSearchMatch> matches =
        await ref.read(subscribersRepositoryProvider).searchWithMatches(query);
    final List<LocalSubscriber> found =
        matches.map((SubscriberSearchMatch m) => m.subscriber).toList(growable: false);
    final Set<int> viaPrevIds = matches
        .where((SubscriberSearchMatch m) => m.matchedByPreviousPhone)
        .map((SubscriberSearchMatch m) => m.subscriber.id)
        .toSet();
    final OfflineGuardrailDecision guardrail =
        await ref.read(collectionRepositoryProvider).evaluateCollectionEligibility();

    LocalSubscriber? refreshedSelected = state.selectedSubscriber;
    if (refreshedSelected != null) {
      refreshedSelected =
          await ref.read(subscribersRepositoryProvider).getById(refreshedSelected.id);
    }

    state = state.copyWith(
      results: found,
      matchedByPreviousPhoneIds: viaPrevIds,
      selectedSubscriber: refreshedSelected,
      guardrailDecision: guardrail,
      isLoading: false,
    );
  }

  Future<void> selectSubscriber(
    LocalSubscriber subscriber, {
    StreetReadingSnapshot? readingSnapshot,
  }) async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final LocalSubscriptionPlan? plan =
        await db.sessionDao.getPlanById(subscriber.subscriptionPlanId);
    final OfflineGuardrailDecision guardrail =
        await ref.read(collectionRepositoryProvider).evaluateCollectionEligibility();

    state = state.copyWith(
      selectedSubscriber: subscriber,
      selectedPlanName: plan?.name ?? 'التعرفة القياسية',
      guardrailDecision: guardrail,
      pendingReadingSnapshot: readingSnapshot,
      clearReadingSnapshot: readingSnapshot == null,
      clearError: true,
      clearPrintWarning: true,
      clearLastReceipt: true,
    );
  }

  Future<void> selectSubscriberById(
    int subscriberId, {
    StreetReadingSnapshot? readingSnapshot,
  }) async {
    final LocalSubscriber? subscriber =
        await ref.read(subscribersRepositoryProvider).getById(subscriberId);
    if (subscriber != null) {
      await selectSubscriber(subscriber, readingSnapshot: readingSnapshot);
    }
  }

  Future<ReceiptData?> collectAndPrint({required int amountPaid}) async {
    final LocalSubscriber? subscriber = state.selectedSubscriber;
    if (subscriber == null) {
      return null;
    }
    if (amountPaid <= 0) {
      state = state.copyWith(errorMessage: 'يرجى إدخال مبلغ صحيح أكبر من صفر.');
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true, clearPrintWarning: true);

    final CollectionRepository repo = ref.read(collectionRepositoryProvider);
    final OfflineGuardrailDecision guardrail =
        await repo.evaluateCollectionEligibility(proposedAmount: amountPaid);

    if (!guardrail.canCollectCash) {
      state = state.copyWith(
        isSubmitting: false,
        guardrailDecision: guardrail,
        errorMessage: guardrail.blockReasonArabic ?? 'التحصيل موقوف مؤقتاً حتى المزامنة.',
      );
      return null;
    }

    try {
      final int previousBalance = subscriber.cachedBalance;
      final DateTime nowUtc = ref.read(monotonicClockProvider).wallClockUtc;

      // Write-Ahead Print Rule: commit payment & balance to SQLite BEFORE printing
      final LocalPaymentsQueueData savedPayment = await repo.collectCashOffline(
        subscriberId: subscriber.id,
        amountPaid: amountPaid,
        collectedAtUtc: nowUtc,
      );

      final AppDatabase db = ref.read(appDatabaseProvider);
      final LocalSessionConfig session = (await db.sessionDao.getSessionConfig())!;
      final LocalSubscriber updatedSubscriber = (await db.subscriberDao.getById(subscriber.id))!;

      bool isOfflineStale = false;
      if (session.lastSyncedServerTimeUtc != null && session.lastSyncedMonotonicMs != null) {
        final double hours = ref.read(serverAnchoredClockProvider).offlineElapsedHours(
              ClockAnchor(
                serverTimeUtc: session.lastSyncedServerTimeUtc!.toUtc(),
                monotonicMs: session.lastSyncedMonotonicMs!,
              ),
            );
        isOfflineStale = hours > 1.0;
      }

      final StreetReadingSnapshot? snap = state.pendingReadingSnapshot;
      final ReceiptData receipt = ReceiptData(
        stationName: session.stationName,
        stationPhone: session.stationPhone,
        localReceiptCode: savedPayment.localReceiptCode,
        collectedAtUtc: savedPayment.collectedAtUtc,
        subscriberName: updatedSubscriber.fullName,
        meterNumber: updatedSubscriber.meterNumber,
        zoneName: updatedSubscriber.zoneName,
        previousReading: snap?.previousReading,
        currentReading: snap?.currentReading,
        consumption: snap?.consumption,
        previousBalance: previousBalance,
        amountPaid: amountPaid,
        remainingBalance: updatedSubscriber.cachedBalance,
        collectorFullName: session.userFullName,
        printCount: savedPayment.printCount,
        isOfflineStale: isOfflineStale,
      );

      // Notify SyncStatusBanner immediately
      ref.read(syncStateVersionProvider.notifier).state++;

      String? printWarning;
      final ThermalPrinterService printer = ref.read(thermalPrinterServiceProvider);
      if (printer.settings.hasSelectedPrinter) {
        try {
          await printer.printReceipt(receipt);
        } catch (e) {
          printWarning =
              'تم حفظ السند محلياً بنجاح، لكن تعذر الاتصال بالطابعة: ${e.toString().replaceFirst('Bad state: ', '')}';
        }
      }

      final OfflineGuardrailDecision postGuardrail = await repo.evaluateCollectionEligibility();
      final List<LocalSubscriber> refreshedList =
          await ref.read(subscribersRepositoryProvider).search(state.query);

      state = state.copyWith(
        results: refreshedList,
        selectedSubscriber: updatedSubscriber,
        guardrailDecision: postGuardrail,
        isSubmitting: false,
        lastReceipt: receipt,
        lastPaymentUuid: savedPayment.clientReceiptUuid,
        printWarningMessage: printWarning,
        clearReadingSnapshot: true,
      );

      return receipt;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceFirst('Bad state: ', ''),
      );
      return null;
    }
  }

  Future<void> reprintLastReceipt() async {
    final String? uuid = state.lastPaymentUuid;
    final ReceiptData? current = state.lastReceipt;
    if (uuid == null || current == null) {
      return;
    }

    final int updatedCount =
        await ref.read(collectionRepositoryProvider).markReceiptReprinted(uuid);

    final ReceiptData copyReceipt = ReceiptData(
      stationName: current.stationName,
      stationPhone: current.stationPhone,
      localReceiptCode: current.localReceiptCode,
      collectedAtUtc: current.collectedAtUtc,
      subscriberName: current.subscriberName,
      meterNumber: current.meterNumber,
      zoneName: current.zoneName,
      previousReading: current.previousReading,
      currentReading: current.currentReading,
      consumption: current.consumption,
      previousBalance: current.previousBalance,
      amountPaid: current.amountPaid,
      remainingBalance: current.remainingBalance,
      collectorFullName: current.collectorFullName,
      printCount: updatedCount,
      isOfflineStale: current.isOfflineStale,
    );

    String? printWarning;
    final ThermalPrinterService printer = ref.read(thermalPrinterServiceProvider);
    if (printer.settings.hasSelectedPrinter) {
      try {
        await printer.printReceipt(copyReceipt);
      } catch (e) {
        printWarning = e.toString().replaceFirst('Bad state: ', '');
      }
    }

    state = state.copyWith(
      lastReceipt: copyReceipt,
      printWarningMessage: printWarning,
      clearPrintWarning: printWarning == null,
    );
  }
}
