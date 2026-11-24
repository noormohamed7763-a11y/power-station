import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/providers/app_providers.dart';
import '../../../database/app_database.dart';
import '../data/subscribers_repository.dart';

enum SubscriberFilter {
  all('الكل'),
  debtors('مديونون'),
  credit('لهم رصيد'),
  disconnection('كشف الفصل');

  const SubscriberFilter(this.label);
  final String label;
}

final class SubscribersState {
  SubscribersState({
    List<LocalSubscriber> subscribers = const <LocalSubscriber>[],
    this.query = '',
    this.filter = SubscriberFilter.all,
    this.disconnectionThreshold = 0,
    this.selectedSubscriber,
    List<LedgerEntryModel> ledgerEntries = const <LedgerEntryModel>[],
    this.isLoadingList = false,
    this.isLoadingLedger = false,
    this.isSubmitting = false,
    this.statusMessage,
    this.errorMessage,
  })  : subscribers = UnmodifiableListView<LocalSubscriber>(subscribers),
        ledgerEntries = UnmodifiableListView<LedgerEntryModel>(ledgerEntries);

  final UnmodifiableListView<LocalSubscriber> subscribers;
  final String query;
  final SubscriberFilter filter;
  final int disconnectionThreshold;
  final LocalSubscriber? selectedSubscriber;
  final UnmodifiableListView<LedgerEntryModel> ledgerEntries;
  final bool isLoadingList;
  final bool isLoadingLedger;
  final bool isSubmitting;
  final String? statusMessage;
  final String? errorMessage;

  List<LocalSubscriber> get filteredSubscribers => switch (filter) {
        SubscriberFilter.all => subscribers.toList(growable: false),
        SubscriberFilter.debtors =>
          subscribers.where((LocalSubscriber s) => s.cachedBalance > 0).toList(growable: false),
        SubscriberFilter.credit =>
          subscribers.where((LocalSubscriber s) => s.cachedBalance < 0).toList(growable: false),
        SubscriberFilter.disconnection => subscribers
            .where(
              (LocalSubscriber s) =>
                  disconnectionThreshold > 0 && s.cachedBalance >= disconnectionThreshold,
            )
            .toList(growable: false),
      };

  SubscribersState copyWith({
    List<LocalSubscriber>? subscribers,
    String? query,
    SubscriberFilter? filter,
    int? disconnectionThreshold,
    LocalSubscriber? selectedSubscriber,
    bool clearSelected = false,
    List<LedgerEntryModel>? ledgerEntries,
    bool? isLoadingList,
    bool? isLoadingLedger,
    bool? isSubmitting,
    String? statusMessage,
    bool clearStatus = false,
    String? errorMessage,
    bool clearError = false,
  }) =>
      SubscribersState(
        subscribers: subscribers ?? this.subscribers,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        disconnectionThreshold: disconnectionThreshold ?? this.disconnectionThreshold,
        selectedSubscriber: clearSelected ? null : (selectedSubscriber ?? this.selectedSubscriber),
        ledgerEntries: ledgerEntries ?? this.ledgerEntries,
        isLoadingList: isLoadingList ?? this.isLoadingList,
        isLoadingLedger: isLoadingLedger ?? this.isLoadingLedger,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

final NotifierProvider<SubscribersController, SubscribersState> subscribersControllerProvider =
    NotifierProvider<SubscribersController, SubscribersState>(SubscribersController.new);

final class SubscribersController extends Notifier<SubscribersState> {
  @override
  SubscribersState build() => SubscribersState();

  Future<void> search(String query) async {
    state = state.copyWith(query: query, isLoadingList: true, clearError: true);
    final LocalSessionConfig? session =
        await ref.read(appDatabaseProvider).sessionDao.getSessionConfig();
    final List<LocalSubscriber> list =
        await ref.read(subscribersRepositoryProvider).search(query, limit: 200);

    state = state.copyWith(
      subscribers: list,
      disconnectionThreshold: session?.disconnectionThreshold ?? 0,
      isLoadingList: false,
    );
  }

  void setFilter(SubscriberFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void clearSelection() {
    state = state.copyWith(clearSelected: true, ledgerEntries: const <LedgerEntryModel>[]);
  }

  Future<void> selectSubscriberById(int subscriberId) async {
    final LocalSubscriber? sub =
        await ref.read(subscribersRepositoryProvider).getById(subscriberId);
    if (sub != null) {
      await selectSubscriber(sub);
    }
  }

  Future<void> selectSubscriber(LocalSubscriber subscriber) async {
    state = state.copyWith(
      selectedSubscriber: subscriber,
      isLoadingLedger: true,
      clearError: true,
      clearStatus: true,
    );

    final AppResult<UnmodifiableListView<LedgerEntryModel>> result =
        await ref.read(subscribersRepositoryProvider).fetchLedger(subscriber.id);

    switch (result) {
      case AppSuccess<UnmodifiableListView<LedgerEntryModel>>(:final UnmodifiableListView<LedgerEntryModel> data):
        state = state.copyWith(ledgerEntries: data, isLoadingLedger: false);
      case AppFailure<UnmodifiableListView<LedgerEntryModel>>(:final String message):
        state = state.copyWith(
          ledgerEntries: const <LedgerEntryModel>[],
          isLoadingLedger: false,
          errorMessage: message,
        );
    }
  }

  Future<AppResult<LocalSubscriber>> createSubscriber({
    required int zoneId,
    required int subscriptionPlanId,
    required int routeSequence,
    required String fullName,
    required String phone,
    required String meterNumber,
    required double initialMeterReading,
    int openingBalance = 0,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearStatus: true);
    final AppResult<LocalSubscriber> result =
        await ref.read(subscribersRepositoryProvider).createSubscriberRemote(
              zoneId: zoneId,
              subscriptionPlanId: subscriptionPlanId,
              routeSequence: routeSequence,
              fullName: fullName,
              phone: phone,
              meterNumber: meterNumber,
              initialMeterReading: initialMeterReading,
              openingBalance: openingBalance,
            );

    switch (result) {
      case AppSuccess<LocalSubscriber>(:final LocalSubscriber data):
        await search(state.query);
        state = state.copyWith(
          isSubmitting: false,
          statusMessage: 'تم تسجيل المشترك "${data.fullName}" بنجاح.',
        );
      case AppFailure<LocalSubscriber>(:final String message):
        state = state.copyWith(isSubmitting: false, errorMessage: message);
    }
    return result;
  }

  Future<AppResult<LedgerEntryModel>> addExtraFee({
    required int subscriberId,
    required int amount,
    required String description,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearStatus: true);
    final AppResult<LedgerEntryModel> result =
        await ref.read(subscribersRepositoryProvider).addExtraFee(
              subscriberId: subscriberId,
              amount: amount,
              description: description,
            );

    switch (result) {
      case AppSuccess<LedgerEntryModel>():
        await search(state.query);
        final LocalSubscriber? updated =
            await ref.read(subscribersRepositoryProvider).getById(subscriberId);
        if (updated != null) {
          await selectSubscriber(updated);
        }
        state = state.copyWith(
          isSubmitting: false,
          statusMessage: 'تمت إضافة الرسوم الإضافية وتحديث كشف الحساب بنجاح.',
        );
      case AppFailure<LedgerEntryModel>(:final String message):
        state = state.copyWith(isSubmitting: false, errorMessage: message);
    }

    return result;
  }
}
