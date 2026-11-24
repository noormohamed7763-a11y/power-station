import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/providers/app_providers.dart';
import '../../../database/app_database.dart';
import '../../../database/daos/subscriber_dao.dart';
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
    Set<int> matchedByPreviousPhoneIds = const <int>{},
    this.query = '',
    this.filter = SubscriberFilter.all,
    this.disconnectionThreshold = 0,
    this.selectedSubscriber,
    List<LedgerEntryModel> ledgerEntries = const <LedgerEntryModel>[],
    List<PhoneHistoryEntryModel> phoneHistory = const <PhoneHistoryEntryModel>[],
    this.isLoadingList = false,
    this.isLoadingLedger = false,
    this.isSubmitting = false,
    this.statusMessage,
    this.errorMessage,
  })  : subscribers = UnmodifiableListView<LocalSubscriber>(subscribers),
        matchedByPreviousPhoneIds = UnmodifiableSetView<int>(matchedByPreviousPhoneIds),
        ledgerEntries = UnmodifiableListView<LedgerEntryModel>(ledgerEntries),
        phoneHistory = UnmodifiableListView<PhoneHistoryEntryModel>(phoneHistory);

  final UnmodifiableListView<LocalSubscriber> subscribers;
  final UnmodifiableSetView<int> matchedByPreviousPhoneIds;
  final String query;
  final SubscriberFilter filter;
  final int disconnectionThreshold;
  final LocalSubscriber? selectedSubscriber;
  final UnmodifiableListView<LedgerEntryModel> ledgerEntries;
  final UnmodifiableListView<PhoneHistoryEntryModel> phoneHistory;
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
    Set<int>? matchedByPreviousPhoneIds,
    String? query,
    SubscriberFilter? filter,
    int? disconnectionThreshold,
    LocalSubscriber? selectedSubscriber,
    bool clearSelected = false,
    List<LedgerEntryModel>? ledgerEntries,
    List<PhoneHistoryEntryModel>? phoneHistory,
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
        matchedByPreviousPhoneIds:
            matchedByPreviousPhoneIds ?? this.matchedByPreviousPhoneIds,
        query: query ?? this.query,
        filter: filter ?? this.filter,
        disconnectionThreshold: disconnectionThreshold ?? this.disconnectionThreshold,
        selectedSubscriber: clearSelected ? null : (selectedSubscriber ?? this.selectedSubscriber),
        ledgerEntries: ledgerEntries ?? this.ledgerEntries,
        phoneHistory: phoneHistory ?? this.phoneHistory,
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
    final List<SubscriberSearchMatch> matches =
        await ref.read(subscribersRepositoryProvider).searchWithMatches(query, limit: 200);

    final List<LocalSubscriber> list =
        matches.map((SubscriberSearchMatch m) => m.subscriber).toList(growable: false);
    final Set<int> viaPrevIds = matches
        .where((SubscriberSearchMatch m) => m.matchedByPreviousPhone)
        .map((SubscriberSearchMatch m) => m.subscriber.id)
        .toSet();

    state = state.copyWith(
      subscribers: list,
      matchedByPreviousPhoneIds: viaPrevIds,
      disconnectionThreshold: session?.disconnectionThreshold ?? 0,
      isLoadingList: false,
    );
  }

  void setFilter(SubscriberFilter filter) {
    state = state.copyWith(filter: filter);
  }

  void clearSelection() {
    state = state.copyWith(
      clearSelected: true,
      ledgerEntries: const <LedgerEntryModel>[],
      phoneHistory: const <PhoneHistoryEntryModel>[],
    );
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
      phoneHistory: const <PhoneHistoryEntryModel>[],
      isLoadingLedger: true,
      clearError: true,
      clearStatus: true,
    );

    final SubscribersRepository repo = ref.read(subscribersRepositoryProvider);
    final AppResult<UnmodifiableListView<LedgerEntryModel>> result =
        await repo.fetchLedger(subscriber.id);

    switch (result) {
      case AppSuccess<UnmodifiableListView<LedgerEntryModel>>(
          :final UnmodifiableListView<LedgerEntryModel> data,
        ):
        state = state.copyWith(
          ledgerEntries: data,
          isLoadingLedger: false,
        );
      case AppFailure<UnmodifiableListView<LedgerEntryModel>>(:final String message):
        state = state.copyWith(
          ledgerEntries: const <LedgerEntryModel>[],
          isLoadingLedger: false,
          errorMessage: message,
        );
    }
  }

  Future<List<PhoneHistoryEntryModel>> loadPhoneHistory(int subscriberId) async {
    try {
      final AppResult<UnmodifiableListView<PhoneHistoryEntryModel>> result =
          await ref.read(subscribersRepositoryProvider).fetchPhoneHistory(subscriberId);
      if (result is AppSuccess<UnmodifiableListView<PhoneHistoryEntryModel>>) {
        state = state.copyWith(phoneHistory: result.data);
        return result.data;
      }
    } catch (_) {
      // Offline or unstubbed API client in isolated tests: gracefully return empty history.
    }
    return const <PhoneHistoryEntryModel>[];
  }

  Future<UnmodifiableListView<LocalSubscriber>> checkPhoneOverlap({
    required String newPhone,
    required int excludeSubscriberId,
  }) =>
      ref.read(subscribersRepositoryProvider).findSubscribersByPhone(
            newPhone,
            excludeSubscriberId: excludeSubscriberId,
          );

  Future<LocalSubscriber> updateSubscriberPhone({
    required int subscriberId,
    required String newPhone,
    required String reason,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true, clearStatus: true);
    try {
      final DateTime nowUtc = ref.read(monotonicClockProvider).wallClockUtc;
      final LocalSubscriber updated =
          await ref.read(subscribersRepositoryProvider).updatePhoneOffline(
                subscriberId: subscriberId,
                newPhone: newPhone,
                reason: reason,
                changedAtUtc: nowUtc,
              );

      ref.read(syncStateVersionProvider.notifier).state++;
      await search(state.query);
      state = state.copyWith(
        selectedSubscriber: updated,
        isSubmitting: false,
        statusMessage: 'تم تحديث رقم هاتف المشترك محلياً بنجاح (${updated.phone}).',
      );
      return updated;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e
            .toString()
            .replaceFirst('Bad state: ', '')
            .replaceFirst('Invalid argument(s): ', ''),
      );
      rethrow;
    }
  }

  Future<void> refreshSelectedSubscriber(int subscriberId, {String? statusMessage}) async {
    await search(state.query);
    final LocalSubscriber? refreshed =
        await ref.read(subscribersRepositoryProvider).getById(subscriberId);
    state = state.copyWith(
      selectedSubscriber: refreshed,
      statusMessage: statusMessage,
      clearStatus: statusMessage == null,
    );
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
