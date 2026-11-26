import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/network/api_client.dart';
import '../domain/admin_dashboard_models.dart';

abstract interface class AdminDataSource {
  Future<AppResult<AdminDashboardSnapshot>> fetchDashboard();

  Future<AppResult<SettlementReceiptSummary>> settleEmployeeCustody({
    required int employeeUserId,
    String? notes,
  });

  Future<AppResult<void>> approvePaymentCancellation(int paymentId);

  Future<AppResult<EmployeeCustodySummary>> createEmployee({
    required String fullName,
    required String phone,
    required String password,
  });

  Future<AppResult<void>> toggleEmployeeStatus({
    required int employeeUserId,
    required bool isActive,
  });

  Future<AppResult<void>> updateStationSettings({
    required int defaultKwhPrice,
    required int weeklyFixedFee,
    required int minimumCharge,
    required int disconnectionThreshold,
    required int maxOverdueWeeks,
    int? maxOfflineCashLimit,
    int? maxOfflineHoursLimit,
  });

  Future<AppResult<int>> createSubscriptionPlan({
    required String name,
    required SubscriptionPlanType planType,
    int? customKwhPrice,
    int? fixedWeeklyAmount,
    int weeklyFixedFee = 0,
    int minimumCharge = 0,
    int discountAmount = 0,
    bool isDefault = false,
  });

  Future<AppResult<int>> openBillingCycle({
    required String cycleName,
    required int lockedKwhPrice,
  });
}

final class AdminRepository implements AdminDataSource {
  const AdminRepository(this._apiClient);

  final PowerStationApiClient _apiClient;

  @override
  Future<AppResult<AdminDashboardSnapshot>> fetchDashboard() async {
    final AppResult<Object?> result = await _apiClient.getJson('/api/v1/admin/dashboard');
    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<AdminDashboardSnapshot>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) =>
        AppSuccess<AdminDashboardSnapshot>(
          _parseDashboard(data is Map<String, Object?> ? data : const <String, Object?>{}),
          serverTimeUtc: serverTimeUtc,
        ),
    };
  }

  @override
  Future<AppResult<SettlementReceiptSummary>> settleEmployeeCustody({
    required int employeeUserId,
    String? notes,
  }) async {
    final AppResult<Object?> result = await _apiClient.postJson(
      '/api/v1/admin/custody/settle',
      body: <String, Object?>{
        'employeeUserId': employeeUserId,
        'notes': notes,
      },
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<SettlementReceiptSummary>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          return AppSuccess<SettlementReceiptSummary>(
            SettlementReceiptSummary(
              settlementId: _asInt(map['settlementId']) ?? 0,
              employeeUserId: _asInt(map['employeeUserId']) ?? employeeUserId,
              totalCollectedAmount: _asInt(map['totalCollectedAmount']) ?? 0,
              receiptsCount: _asInt(map['receiptsCount']) ?? 0,
              settledAtUtc: _parseDateTime(map['settledAtUtc']) ?? DateTime.now().toUtc(),
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  @override
  Future<AppResult<void>> approvePaymentCancellation(int paymentId) async {
    final AppResult<Object?> result = await _apiClient.postJson(
      '/api/v1/admin/payments/$paymentId/approve-cancel',
    );
    return _mapVoid(result);
  }

  @override
  Future<AppResult<EmployeeCustodySummary>> createEmployee({
    required String fullName,
    required String phone,
    required String password,
  }) async {
    final AppResult<Object?> result = await _apiClient.postJson(
      '/api/v1/admin/users',
      body: <String, Object?>{
        'fullName': fullName.trim(),
        'phone': phone.toYemeniPhone(),
        'password': password,
      },
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<EmployeeCustodySummary>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          return AppSuccess<EmployeeCustodySummary>(
            EmployeeCustodySummary(
              employeeUserId: _asInt(map['id']) ?? 0,
              fullName: (map['fullName'] as String?) ?? fullName.trim(),
              phone: (map['phone'] as String?) ?? phone.toYemeniPhone(),
              isActive: map['isActive'] != false,
              unsettledCustodyAmount: 0,
              unsettledReceiptsCount: 0,
              pendingCancellationsCount: 0,
              lastSyncAtUtc: _parseDateTime(map['lastSyncAtUtc']),
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  @override
  Future<AppResult<void>> toggleEmployeeStatus({
    required int employeeUserId,
    required bool isActive,
  }) async {
    final AppResult<Object?> result = await _apiClient.patchJson(
      '/api/v1/admin/users/$employeeUserId/status',
      body: <String, Object?>{'isActive': isActive},
    );
    return _mapVoid(result);
  }

  @override
  Future<AppResult<void>> updateStationSettings({
    required int defaultKwhPrice,
    required int weeklyFixedFee,
    required int minimumCharge,
    required int disconnectionThreshold,
    required int maxOverdueWeeks,
    int? maxOfflineCashLimit,
    int? maxOfflineHoursLimit,
  }) async {
    final AppResult<Object?> result = await _apiClient.putJson(
      '/api/v1/admin/station/settings',
      body: <String, Object?>{
        'defaultKwhPrice': defaultKwhPrice,
        'weeklyFixedFee': weeklyFixedFee,
        'minimumCharge': minimumCharge,
        'disconnectionThreshold': disconnectionThreshold,
        'maxOverdueWeeks': maxOverdueWeeks,
        'maxOfflineCashLimit': maxOfflineCashLimit,
        'maxOfflineHoursLimit': maxOfflineHoursLimit,
      },
    );
    return _mapVoid(result);
  }

  @override
  Future<AppResult<int>> createSubscriptionPlan({
    required String name,
    required SubscriptionPlanType planType,
    int? customKwhPrice,
    int? fixedWeeklyAmount,
    int weeklyFixedFee = 0,
    int minimumCharge = 0,
    int discountAmount = 0,
    bool isDefault = false,
  }) async {
    final AppResult<Object?> result = await _apiClient.postJson(
      '/api/v1/admin/plans',
      body: <String, Object?>{
        'name': name.trim(),
        'planType': planType.code,
        'customKwhPrice': customKwhPrice,
        'fixedWeeklyAmount': fixedWeeklyAmount,
        'weeklyFixedFee': weeklyFixedFee,
        'minimumCharge': minimumCharge,
        'discountAmount': discountAmount,
        'isDefault': isDefault,
      },
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<int>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) =>
        AppSuccess<int>(_asInt(data) ?? 0, serverTimeUtc: serverTimeUtc),
    };
  }

  @override
  Future<AppResult<int>> openBillingCycle({
    required String cycleName,
    required int lockedKwhPrice,
  }) async {
    final AppResult<Object?> result = await _apiClient.postJson(
      '/api/v1/admin/cycles',
      body: <String, Object?>{
        'cycleName': cycleName.trim(),
        'lockedKwhPrice': lockedKwhPrice,
      },
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<int>(code: code, message: message, statusCode: statusCode),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) =>
        AppSuccess<int>(_asInt(data) ?? 0, serverTimeUtc: serverTimeUtc),
    };
  }

  static AppResult<void> _mapVoid(AppResult<Object?> result) => switch (result) {
        AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
          AppFailure<void>(code: code, message: message, statusCode: statusCode),
        AppSuccess<Object?>(:final DateTime? serverTimeUtc) =>
          AppSuccess<void>(null, serverTimeUtc: serverTimeUtc),
      };

  static AdminDashboardSnapshot _parseDashboard(Map<String, Object?> data) {
    final List<EmployeeCustodySummary> custodies = <EmployeeCustodySummary>[];
    final Object? rawCustodies = data['employeeCustodies'];
    if (rawCustodies is List<Object?>) {
      for (final Object? item in rawCustodies) {
        if (item is Map<String, Object?>) {
          custodies.add(
            EmployeeCustodySummary(
              employeeUserId: _asInt(item['employeeUserId']) ?? 0,
              fullName: (item['fullName'] as String?) ?? '',
              phone: (item['phone'] as String?) ?? '',
              isActive: item['isActive'] != false,
              lastSyncAtUtc: _parseDateTime(item['lastSyncAtUtc']),
              unsettledCustodyAmount: _asInt(item['unsettledCustodyAmount']) ?? 0,
              unsettledReceiptsCount: _asInt(item['unsettledReceiptsCount']) ?? 0,
              pendingCancellationsCount: _asInt(item['pendingCancellationsCount']) ?? 0,
            ),
          );
        }
      }
    }

    final List<PendingCancellationItem> pending = <PendingCancellationItem>[];
    final Object? rawPending = data['pendingCancellations'];
    if (rawPending is List<Object?>) {
      for (final Object? item in rawPending) {
        if (item is Map<String, Object?>) {
          pending.add(
            PendingCancellationItem(
              paymentId: _asInt(item['paymentId']) ?? 0,
              localReceiptCode: (item['localReceiptCode'] as String?) ?? '',
              subscriberId: _asInt(item['subscriberId']) ?? 0,
              collectedByUserId: _asInt(item['collectedByUserId']) ?? 0,
              amountPaid: _asInt(item['amountPaid']) ?? 0,
              cancellationReason: item['cancellationReason'] as String?,
              collectedAtUtc: _parseDateTime(item['collectedAtUtc']) ?? DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    final List<DisconnectionCandidateItem> disconnections = <DisconnectionCandidateItem>[];
    final Object? rawDisconnections = data['disconnectionList'];
    if (rawDisconnections is List<Object?>) {
      for (final Object? item in rawDisconnections) {
        if (item is Map<String, Object?>) {
          disconnections.add(
            DisconnectionCandidateItem(
              subscriberId: _asInt(item['subscriberId']) ?? 0,
              fullName: (item['fullName'] as String?) ?? '',
              phone: (item['phone'] as String?) ?? '',
              meterNumber: (item['meterNumber'] as String?) ?? '',
              cachedBalance: _asInt(item['cachedBalance']) ?? 0,
              unpaidOverdueWeeks: _asInt(item['unpaidOverdueWeeks']) ?? 0,
              exceedsDebtThreshold: item['exceedsDebtThreshold'] == true,
              exceedsOverdueWeeks: item['exceedsOverdueWeeks'] == true,
            ),
          );
        }
      }
    }

    final FieldAlertsSnapshot fieldAlerts = _parseFieldAlerts(data['fieldAlerts']);
    final SmsStatusSummary smsStatus = parseSmsStatusSummary(data['smsStatus']);
    final LicenseSummary? license = parseLicenseSummary(data['license']);

    return AdminDashboardSnapshot(
      totalUnsettledCustodyAmount: _asInt(data['totalUnsettledCustodyAmount']) ?? 0,
      employeeCustodies: custodies,
      pendingCancellations: pending,
      disconnectionList: disconnections,
      fieldAlerts: fieldAlerts,
      smsStatus: smsStatus,
      license: license,
    );
  }

  static LicenseSummary? parseLicenseSummary(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return null;
    }

    return LicenseSummary(
      status: LicenseStatus.fromCode(_asInt(raw['status']) ?? 1),
      expiresAtUtc: _parseDateTime(raw['expiresAtUtc']) ?? DateTime.now().toUtc(),
      daysRemaining: _asInt(raw['daysRemaining']) ?? 0,
      isPerpetual: raw['isPerpetual'] == true,
      arabicNotice: raw['arabicNotice'] as String?,
    );
  }

  static SmsStatusSummary parseSmsStatusSummary(Object? raw) {
    if (raw is! Map<String, Object?>) {
      return SmsStatusSummary.empty;
    }

    return SmsStatusSummary(
      isSmsEnabled: raw['isSmsEnabled'] == true,
      sendPhoneChangeAlertToOldNumber: raw['sendPhoneChangeAlertToOldNumber'] != false,
      hasGatewayApiKey: raw['hasGatewayApiKey'] == true,
      isGatewayPaused: raw['isGatewayPaused'] == true,
      consecutiveFailures: _asInt(raw['consecutiveFailures']) ?? 0,
      pendingCount: _asInt(raw['pendingCount']) ?? 0,
      claimedCount: _asInt(raw['claimedCount']) ?? 0,
      failedCount: _asInt(raw['failedCount']) ?? 0,
      sentTodayCount: _asInt(raw['sentTodayCount']) ?? 0,
      lastHeartbeatUtc: _parseDateTime(raw['lastHeartbeatUtc']),
      alertMessageArabic: raw['alertMessageArabic'] as String?,
    );
  }

  static FieldAlertsSnapshot _parseFieldAlerts(Object? rawFieldAlerts) {
    if (rawFieldAlerts is! Map<String, Object?>) {
      return FieldAlertsSnapshot.empty;
    }

    final List<ReadingAnomalyAlertItem> anomalies = <ReadingAnomalyAlertItem>[];
    final Object? rawAnomalies = rawFieldAlerts['consumptionAnomalies'];
    if (rawAnomalies is List<Object?>) {
      for (final Object? item in rawAnomalies) {
        if (item is Map<String, Object?>) {
          anomalies.add(
            ReadingAnomalyAlertItem(
              readingId: _asInt(item['readingId']) ?? 0,
              subscriberId: _asInt(item['subscriberId']) ?? 0,
              subscriberName: (item['subscriberName'] as String?) ?? '',
              meterNumber: (item['meterNumber'] as String?) ?? '',
              readByUserId: _asInt(item['readByUserId']) ?? 0,
              employeeName: (item['employeeName'] as String?) ?? '',
              previousReading: _asDouble(item['previousReading']) ?? 0,
              currentReading: _asDouble(item['currentReading']) ?? 0,
              consumption: _asDouble(item['consumption']) ?? 0,
              anomalyType: ReadingAnomalyType.fromCode(_asInt(item['anomalyType']) ?? 0),
              anomalyNotes: item['anomalyNotes'] as String?,
              readAtUtc: _parseDateTime(item['readAtUtc']) ?? DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    final List<PhoneChangeAlertItem> phoneChanges = <PhoneChangeAlertItem>[];
    final Object? rawPhones = rawFieldAlerts['phoneChanges'];
    if (rawPhones is List<Object?>) {
      for (final Object? item in rawPhones) {
        if (item is Map<String, Object?>) {
          phoneChanges.add(
            PhoneChangeAlertItem(
              historyId: _asInt(item['historyId']) ?? 0,
              subscriberId: _asInt(item['subscriberId']) ?? 0,
              subscriberName: (item['subscriberName'] as String?) ?? '',
              meterNumber: (item['meterNumber'] as String?) ?? '',
              oldPhone: (item['oldPhone'] as String?) ?? '',
              newPhone: (item['newPhone'] as String?) ?? '',
              changedByUserId: _asInt(item['changedByUserId']) ?? 0,
              employeeName: (item['employeeName'] as String?) ?? '',
              reason: (item['reason'] as String?) ?? '',
              changedAtUtc: _parseDateTime(item['changedAtUtc']) ?? DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    final List<MeterReplacementAlertItem> replacements = <MeterReplacementAlertItem>[];
    final Object? rawReplacements = rawFieldAlerts['meterReplacements'];
    if (rawReplacements is List<Object?>) {
      for (final Object? item in rawReplacements) {
        if (item is Map<String, Object?>) {
          replacements.add(
            MeterReplacementAlertItem(
              replacementId: _asInt(item['replacementId']) ?? 0,
              subscriberId: _asInt(item['subscriberId']) ?? 0,
              subscriberName: (item['subscriberName'] as String?) ?? '',
              oldMeterNumber: (item['oldMeterNumber'] as String?) ?? '',
              newMeterNumber: (item['newMeterNumber'] as String?) ?? '',
              replacementType:
                  MeterReplacementType.fromCode(_asInt(item['replacementType']) ?? 1),
              oldMeterFinalReading: _asDouble(item['oldMeterFinalReading']) ?? 0,
              newMeterInitialReading: _asDouble(item['newMeterInitialReading']) ?? 0,
              replacedByUserId: _asInt(item['replacedByUserId']) ?? 0,
              employeeName: (item['employeeName'] as String?) ?? '',
              reason: (item['reason'] as String?) ?? '',
              replacedAtUtc: _parseDateTime(item['replacedAtUtc']) ?? DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    return FieldAlertsSnapshot(
      consumptionAnomalies: anomalies,
      phoneChanges: phoneChanges,
      meterReplacements: replacements,
    );
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);

  static double? _asDouble(Object? raw) => raw is num ? raw.toDouble() : null;

  static DateTime? _parseDateTime(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
}
