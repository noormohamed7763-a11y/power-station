import 'dart:collection';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/network/api_client.dart';
import '../../../database/app_database.dart';
import '../../../database/daos/subscriber_dao.dart';

enum LedgerEntryType {
  openingBalance(1, 'رصيد افتتاحي'),
  weeklyInvoiceDebit(2, 'فاتورة أسبوعية'),
  paymentCredit(3, 'سند قبض (سداد)'),
  paymentReversalDebit(4, 'عكس سند ملغى'),
  extraFeeDebit(5, 'رسوم إضافية'),
  readingAdjustment(6, 'تسوية قراءة');

  const LedgerEntryType(this.code, this.arabicLabel);

  final int code;
  final String arabicLabel;

  static LedgerEntryType fromCode(int code) => switch (code) {
        1 => LedgerEntryType.openingBalance,
        2 => LedgerEntryType.weeklyInvoiceDebit,
        3 => LedgerEntryType.paymentCredit,
        4 => LedgerEntryType.paymentReversalDebit,
        5 => LedgerEntryType.extraFeeDebit,
        6 => LedgerEntryType.readingAdjustment,
        _ => LedgerEntryType.openingBalance,
      };
}

final class LedgerEntryModel {
  const LedgerEntryModel({
    required this.id,
    required this.entryType,
    required this.amount,
    required this.balanceAfter,
    required this.createdByUserId,
    required this.description,
    required this.createdAtUtc,
    this.referenceId,
  });

  final int id;
  final LedgerEntryType entryType;
  final int? referenceId;
  final int amount;
  final int balanceAfter;
  final int createdByUserId;
  final String description;
  final DateTime createdAtUtc;

  bool get isDebit => amount > 0;
  bool get isCredit => amount < 0;
}

final class PhoneHistoryEntryModel {
  const PhoneHistoryEntryModel({
    required this.id,
    required this.clientUuid,
    required this.oldPhone,
    required this.newPhone,
    required this.changedByUserId,
    required this.deviceId,
    required this.reason,
    required this.changedAtUtc,
  });

  final int id;
  final String clientUuid;
  final String oldPhone;
  final String newPhone;
  final int changedByUserId;
  final String deviceId;
  final String reason;
  final DateTime changedAtUtc;
}

final class SubscribersRepository {
  const SubscribersRepository(
    this._db, {
    PowerStationApiClient? apiClient,
    Uuid uuid = const Uuid(),
  })  : _apiClient = apiClient,
        _uuid = uuid;

  final AppDatabase _db;
  final PowerStationApiClient? _apiClient;
  final Uuid _uuid;

  Future<UnmodifiableListView<LocalSubscriber>> search(String query, {int limit = 30}) async {
    final List<LocalSubscriber> rows = await _db.subscriberDao.search(query, limit: limit);
    return UnmodifiableListView<LocalSubscriber>(rows);
  }

  Future<UnmodifiableListView<SubscriberSearchMatch>> searchWithMatches(
    String query, {
    int limit = 30,
  }) async {
    final List<SubscriberSearchMatch> rows =
        await _db.subscriberDao.searchWithMatches(query, limit: limit);
    return UnmodifiableListView<SubscriberSearchMatch>(rows);
  }

  Future<UnmodifiableListView<LocalSubscriber>> findSubscribersByPhone(
    String rawPhone, {
    int? excludeSubscriberId,
  }) async {
    final List<LocalSubscriber> rows = await _db.fieldHardeningDao.findSubscribersByPhone(
      rawPhone,
      excludeSubscriberId: excludeSubscriberId,
    );
    return UnmodifiableListView<LocalSubscriber>(rows);
  }

  Future<LocalSubscriber> updatePhoneOffline({
    required int subscriberId,
    required String newPhone,
    required String reason,
    required DateTime changedAtUtc,
  }) async {
    final LocalSessionConfig? session = await _db.sessionDao.getSessionConfig();
    final String deviceId = session?.deviceId ?? 'MOBILE';

    return _db.fieldHardeningDao.updateSubscriberPhoneLocally(
      clientUuid: _uuid.v4(),
      subscriberId: subscriberId,
      newPhone: newPhone,
      reason: reason,
      deviceId: deviceId,
      changedAtUtc: changedAtUtc,
    );
  }

  Future<AppResult<UnmodifiableListView<PhoneHistoryEntryModel>>> fetchPhoneHistory(
    int subscriberId,
  ) async {
    final PowerStationApiClient? api = _apiClient;
    if (api == null) {
      return const AppFailure<UnmodifiableListView<PhoneHistoryEntryModel>>(
        code: 'OFFLINE',
        message: 'سجل أرقام الهواتف الكامل متاح عند الاتصال بالخادم.',
      );
    }

    final AppResult<Object?> result =
        await api.getJson('/api/v1/subscribers/$subscriberId/phone-history');

    if (result is AppFailure<Object?>) {
      return AppFailure<UnmodifiableListView<PhoneHistoryEntryModel>>(
        code: result.code,
        message: result.message,
        statusCode: result.statusCode,
      );
    }

    final AppSuccess<Object?> success = result as AppSuccess<Object?>;
    final List<PhoneHistoryEntryModel> entries = <PhoneHistoryEntryModel>[];
    if (success.data is List<Object?>) {
      for (final Object? item in success.data! as List<Object?>) {
        if (item is Map<String, Object?>) {
          entries.add(
            PhoneHistoryEntryModel(
              id: _asInt(item['id']) ?? 0,
              clientUuid: (item['clientUuid'] as String?) ?? '',
              oldPhone: (item['oldPhone'] as String?) ?? '',
              newPhone: (item['newPhone'] as String?) ?? '',
              changedByUserId: _asInt(item['changedByUserId']) ?? 0,
              deviceId: (item['deviceId'] as String?) ?? '',
              reason: (item['reason'] as String?) ?? '',
              changedAtUtc: _parseDateTime(item['changedAtUtc']) ?? DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    return AppSuccess<UnmodifiableListView<PhoneHistoryEntryModel>>(
      UnmodifiableListView<PhoneHistoryEntryModel>(entries),
      serverTimeUtc: success.serverTimeUtc,
    );
  }

  Future<UnmodifiableListView<LocalSubscriber>> getZoneRoute(int zoneId) async {
    final List<LocalSubscriber> rows = await _db.subscriberDao.getByZoneRoute(zoneId);
    return UnmodifiableListView<LocalSubscriber>(rows);
  }

  Future<LocalSubscriber?> getById(int subscriberId) =>
      _db.subscriberDao.getById(subscriberId);

  Future<AppResult<LocalSubscriber>> createSubscriberRemote({
    required int zoneId,
    required int subscriptionPlanId,
    required int routeSequence,
    required String fullName,
    required String phone,
    required String meterNumber,
    required double initialMeterReading,
    int openingBalance = 0,
  }) async {
    final PowerStationApiClient? api = _apiClient;
    if (api == null) {
      return const AppFailure<LocalSubscriber>(
        code: 'OFFLINE',
        message: 'تسجيل مشترك جديد يتطلب الاتصال بالخادم.',
      );
    }

    final AppResult<Object?> result = await api.postJson(
      '/api/v1/subscribers',
      body: <String, Object?>{
        'zoneId': zoneId,
        'subscriptionPlanId': subscriptionPlanId,
        'routeSequence': routeSequence,
        'fullName': fullName.trim(),
        'phone': phone.toYemeniPhone(),
        'meterNumber': meterNumber.normalizeDigits().trim(),
        'initialMeterReading': initialMeterReading,
        'openingBalance': openingBalance,
      },
    );

    if (result is AppFailure<Object?>) {
      return AppFailure<LocalSubscriber>(
        code: result.code,
        message: result.message,
        statusCode: result.statusCode,
      );
    }

    final AppSuccess<Object?> success = result as AppSuccess<Object?>;
    final Map<String, Object?> map =
        success.data is Map<String, Object?> ? success.data! as Map<String, Object?> : const <String, Object?>{};

    final int newId = _asInt(map['id']) ?? 0;
    final DateTime now = success.serverTimeUtc ?? DateTime.now().toUtc();

    await _db.subscriberDao.upsertSubscribers(<LocalSubscribersCompanion>[
      LocalSubscribersCompanion.insert(
        id: Value(newId),
        zoneId: _asInt(map['zoneId']) ?? zoneId,
        subscriptionPlanId: _asInt(map['subscriptionPlanId']) ?? subscriptionPlanId,
        routeSequence: _asInt(map['routeSequence']) ?? routeSequence,
        fullName: (map['fullName'] as String?) ?? fullName.trim(),
        normalizedName: (map['normalizedName'] as String?) ?? fullName.normalizeArabic(),
        phone: (map['phone'] as String?) ?? phone.toYemeniPhone(),
        previousPhone: Value(map['previousPhone'] as String?),
        phoneUpdatedAtUtc: Value(_parseDateTime(map['phoneUpdatedAtUtc'])),
        meterNumber: (map['meterNumber'] as String?) ?? meterNumber.normalizeDigits().trim(),
        lastMeterReading: _asDouble(map['lastMeterReading']) ?? initialMeterReading,
        cachedBalance: _asInt(map['cachedBalance']) ?? openingBalance,
        serviceStatus: _asInt(map['serviceStatus']) ?? ServiceStatus.active.code,
        updatedAtUtc: now,
      ),
    ]);

    final LocalSubscriber? saved = await _db.subscriberDao.getById(newId);
    if (saved == null) {
      return const AppFailure<LocalSubscriber>(
        code: 'LOCAL_SYNC_ERROR',
        message: 'تم إنشاء المشترك ولكن تعذر حفظه محلياً.',
      );
    }

    return AppSuccess<LocalSubscriber>(saved, serverTimeUtc: success.serverTimeUtc);
  }

  Future<AppResult<UnmodifiableListView<LedgerEntryModel>>> fetchLedger(
    int subscriberId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final PowerStationApiClient? api = _apiClient;
    if (api == null) {
      return const AppFailure<UnmodifiableListView<LedgerEntryModel>>(
        code: 'OFFLINE',
        message: 'عرض كشف الحساب الكامل يتطلب الاتصال بالخادم.',
      );
    }

    final AppResult<Object?> result = await api.getJson(
      '/api/v1/subscribers/$subscriberId/ledger',
      queryParameters: <String, Object?>{'page': page, 'pageSize': pageSize},
    );

    if (result is AppFailure<Object?>) {
      return AppFailure<UnmodifiableListView<LedgerEntryModel>>(
        code: result.code,
        message: result.message,
        statusCode: result.statusCode,
      );
    }

    final AppSuccess<Object?> success = result as AppSuccess<Object?>;
    final Map<String, Object?> map =
        success.data is Map<String, Object?> ? success.data! as Map<String, Object?> : const <String, Object?>{};

    final List<LedgerEntryModel> entries = <LedgerEntryModel>[];
    final Object? rawItems = map['items'];
    if (rawItems is List<Object?>) {
      for (final Object? item in rawItems) {
        if (item is Map<String, Object?>) {
          entries.add(_parseLedgerEntry(item));
        }
      }
    }

    return AppSuccess<UnmodifiableListView<LedgerEntryModel>>(
      UnmodifiableListView<LedgerEntryModel>(entries),
      serverTimeUtc: success.serverTimeUtc,
    );
  }

  Future<AppResult<LedgerEntryModel>> addExtraFee({
    required int subscriberId,
    required int amount,
    required String description,
  }) async {
    final PowerStationApiClient? api = _apiClient;
    if (api == null) {
      return const AppFailure<LedgerEntryModel>(
        code: 'OFFLINE',
        message: 'إضافة الرسوم الإضافية تتطلب الاتصال بالخادم.',
      );
    }

    final AppResult<Object?> result = await api.postJson(
      '/api/v1/subscribers/$subscriberId/extra-fee',
      body: <String, Object?>{
        'amount': amount,
        'description': description.trim(),
      },
    );

    if (result is AppFailure<Object?>) {
      return AppFailure<LedgerEntryModel>(
        code: result.code,
        message: result.message,
        statusCode: result.statusCode,
      );
    }

    final AppSuccess<Object?> success = result as AppSuccess<Object?>;
    final Map<String, Object?> map =
        success.data is Map<String, Object?> ? success.data! as Map<String, Object?> : const <String, Object?>{};
    final LedgerEntryModel entry = _parseLedgerEntry(map);

    final LocalSubscriber? localSub = await _db.subscriberDao.getById(subscriberId);
    if (localSub != null) {
      await _db.subscriberDao.upsertSubscribers(<LocalSubscribersCompanion>[
        LocalSubscribersCompanion(
          id: Value(localSub.id),
          zoneId: Value(localSub.zoneId),
          zoneName: Value(localSub.zoneName),
          subscriptionPlanId: Value(localSub.subscriptionPlanId),
          routeSequence: Value(localSub.routeSequence),
          fullName: Value(localSub.fullName),
          normalizedName: Value(localSub.normalizedName),
          phone: Value(localSub.phone),
          previousPhone: Value(localSub.previousPhone),
          phoneUpdatedAtUtc: Value(localSub.phoneUpdatedAtUtc),
          meterNumber: Value(localSub.meterNumber),
          lastMeterReading: Value(localSub.lastMeterReading),
          cachedBalance: Value(entry.balanceAfter),
          serviceStatus: Value(localSub.serviceStatus),
          updatedAtUtc: Value(entry.createdAtUtc),
        ),
      ]);
    }

    return AppSuccess<LedgerEntryModel>(entry, serverTimeUtc: success.serverTimeUtc);
  }

  static LedgerEntryModel _parseLedgerEntry(Map<String, Object?> item) => LedgerEntryModel(
        id: _asInt(item['id']) ?? 0,
        entryType: LedgerEntryType.fromCode(_asInt(item['entryType']) ?? 1),
        referenceId: _asInt(item['referenceId']),
        amount: _asInt(item['amount']) ?? 0,
        balanceAfter: _asInt(item['balanceAfter']) ?? 0,
        createdByUserId: _asInt(item['createdByUserId']) ?? 0,
        description: (item['description'] as String?) ?? '',
        createdAtUtc: _parseDateTime(item['createdAtUtc']) ?? DateTime.now().toUtc(),
      );

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static double? _asDouble(Object? raw) => raw is num ? raw.toDouble() : null;

  static DateTime? _parseDateTime(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
}
