// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalSessionConfigsTable extends LocalSessionConfigs
    with TableInfo<$LocalSessionConfigsTable, LocalSessionConfig> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSessionConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _stationIdMeta = const VerificationMeta(
    'stationId',
  );
  @override
  late final GeneratedColumn<int> stationId = GeneratedColumn<int>(
    'station_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stationNameMeta = const VerificationMeta(
    'stationName',
  );
  @override
  late final GeneratedColumn<String> stationName = GeneratedColumn<String>(
    'station_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stationPhoneMeta = const VerificationMeta(
    'stationPhone',
  );
  @override
  late final GeneratedColumn<String> stationPhone = GeneratedColumn<String>(
    'station_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeBillingCycleIdMeta =
      const VerificationMeta('activeBillingCycleId');
  @override
  late final GeneratedColumn<int> activeBillingCycleId = GeneratedColumn<int>(
    'active_billing_cycle_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeCycleNameMeta = const VerificationMeta(
    'activeCycleName',
  );
  @override
  late final GeneratedColumn<String> activeCycleName = GeneratedColumn<String>(
    'active_cycle_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeLockedKwhPriceMeta =
      const VerificationMeta('activeLockedKwhPrice');
  @override
  late final GeneratedColumn<int> activeLockedKwhPrice = GeneratedColumn<int>(
    'active_locked_kwh_price',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userFullNameMeta = const VerificationMeta(
    'userFullName',
  );
  @override
  late final GeneratedColumn<String> userFullName = GeneratedColumn<String>(
    'user_full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userRoleMeta = const VerificationMeta(
    'userRole',
  );
  @override
  late final GeneratedColumn<int> userRole = GeneratedColumn<int>(
    'user_role',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isUserActiveMeta = const VerificationMeta(
    'isUserActive',
  );
  @override
  late final GeneratedColumn<bool> isUserActive = GeneratedColumn<bool>(
    'is_user_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_user_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _receiptCounterMeta = const VerificationMeta(
    'receiptCounter',
  );
  @override
  late final GeneratedColumn<int> receiptCounter = GeneratedColumn<int>(
    'receipt_counter',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastPulledAtUtcMeta = const VerificationMeta(
    'lastPulledAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> lastPulledAtUtc =
      GeneratedColumn<DateTime>(
        'last_pulled_at_utc',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSyncedServerTimeUtcMeta =
      const VerificationMeta('lastSyncedServerTimeUtc');
  @override
  late final GeneratedColumn<DateTime> lastSyncedServerTimeUtc =
      GeneratedColumn<DateTime>(
        'last_synced_server_time_utc',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastSyncedMonotonicMsMeta =
      const VerificationMeta('lastSyncedMonotonicMs');
  @override
  late final GeneratedColumn<int> lastSyncedMonotonicMs = GeneratedColumn<int>(
    'last_synced_monotonic_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _disconnectionThresholdMeta =
      const VerificationMeta('disconnectionThreshold');
  @override
  late final GeneratedColumn<int> disconnectionThreshold = GeneratedColumn<int>(
    'disconnection_threshold',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _maxOverdueWeeksMeta = const VerificationMeta(
    'maxOverdueWeeks',
  );
  @override
  late final GeneratedColumn<int> maxOverdueWeeks = GeneratedColumn<int>(
    'max_overdue_weeks',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _maxOfflineCashLimitMeta =
      const VerificationMeta('maxOfflineCashLimit');
  @override
  late final GeneratedColumn<int> maxOfflineCashLimit = GeneratedColumn<int>(
    'max_offline_cash_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxOfflineHoursLimitMeta =
      const VerificationMeta('maxOfflineHoursLimit');
  @override
  late final GeneratedColumn<int> maxOfflineHoursLimit = GeneratedColumn<int>(
    'max_offline_hours_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasPendingChangesMeta = const VerificationMeta(
    'hasPendingChanges',
  );
  @override
  late final GeneratedColumn<bool> hasPendingChanges = GeneratedColumn<bool>(
    'has_pending_changes',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_pending_changes" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    stationId,
    stationName,
    stationPhone,
    activeBillingCycleId,
    activeCycleName,
    activeLockedKwhPrice,
    userId,
    userFullName,
    userRole,
    isUserActive,
    deviceId,
    receiptCounter,
    lastPulledAtUtc,
    lastSyncedServerTimeUtc,
    lastSyncedMonotonicMs,
    disconnectionThreshold,
    maxOverdueWeeks,
    maxOfflineCashLimit,
    maxOfflineHoursLimit,
    hasPendingChanges,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_session_config';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSessionConfig> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('station_id')) {
      context.handle(
        _stationIdMeta,
        stationId.isAcceptableOrUnknown(data['station_id']!, _stationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_stationIdMeta);
    }
    if (data.containsKey('station_name')) {
      context.handle(
        _stationNameMeta,
        stationName.isAcceptableOrUnknown(
          data['station_name']!,
          _stationNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stationNameMeta);
    }
    if (data.containsKey('station_phone')) {
      context.handle(
        _stationPhoneMeta,
        stationPhone.isAcceptableOrUnknown(
          data['station_phone']!,
          _stationPhoneMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_stationPhoneMeta);
    }
    if (data.containsKey('active_billing_cycle_id')) {
      context.handle(
        _activeBillingCycleIdMeta,
        activeBillingCycleId.isAcceptableOrUnknown(
          data['active_billing_cycle_id']!,
          _activeBillingCycleIdMeta,
        ),
      );
    }
    if (data.containsKey('active_cycle_name')) {
      context.handle(
        _activeCycleNameMeta,
        activeCycleName.isAcceptableOrUnknown(
          data['active_cycle_name']!,
          _activeCycleNameMeta,
        ),
      );
    }
    if (data.containsKey('active_locked_kwh_price')) {
      context.handle(
        _activeLockedKwhPriceMeta,
        activeLockedKwhPrice.isAcceptableOrUnknown(
          data['active_locked_kwh_price']!,
          _activeLockedKwhPriceMeta,
        ),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('user_full_name')) {
      context.handle(
        _userFullNameMeta,
        userFullName.isAcceptableOrUnknown(
          data['user_full_name']!,
          _userFullNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_userFullNameMeta);
    }
    if (data.containsKey('user_role')) {
      context.handle(
        _userRoleMeta,
        userRole.isAcceptableOrUnknown(data['user_role']!, _userRoleMeta),
      );
    } else if (isInserting) {
      context.missing(_userRoleMeta);
    }
    if (data.containsKey('is_user_active')) {
      context.handle(
        _isUserActiveMeta,
        isUserActive.isAcceptableOrUnknown(
          data['is_user_active']!,
          _isUserActiveMeta,
        ),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('receipt_counter')) {
      context.handle(
        _receiptCounterMeta,
        receiptCounter.isAcceptableOrUnknown(
          data['receipt_counter']!,
          _receiptCounterMeta,
        ),
      );
    }
    if (data.containsKey('last_pulled_at_utc')) {
      context.handle(
        _lastPulledAtUtcMeta,
        lastPulledAtUtc.isAcceptableOrUnknown(
          data['last_pulled_at_utc']!,
          _lastPulledAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_server_time_utc')) {
      context.handle(
        _lastSyncedServerTimeUtcMeta,
        lastSyncedServerTimeUtc.isAcceptableOrUnknown(
          data['last_synced_server_time_utc']!,
          _lastSyncedServerTimeUtcMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_monotonic_ms')) {
      context.handle(
        _lastSyncedMonotonicMsMeta,
        lastSyncedMonotonicMs.isAcceptableOrUnknown(
          data['last_synced_monotonic_ms']!,
          _lastSyncedMonotonicMsMeta,
        ),
      );
    }
    if (data.containsKey('disconnection_threshold')) {
      context.handle(
        _disconnectionThresholdMeta,
        disconnectionThreshold.isAcceptableOrUnknown(
          data['disconnection_threshold']!,
          _disconnectionThresholdMeta,
        ),
      );
    }
    if (data.containsKey('max_overdue_weeks')) {
      context.handle(
        _maxOverdueWeeksMeta,
        maxOverdueWeeks.isAcceptableOrUnknown(
          data['max_overdue_weeks']!,
          _maxOverdueWeeksMeta,
        ),
      );
    }
    if (data.containsKey('max_offline_cash_limit')) {
      context.handle(
        _maxOfflineCashLimitMeta,
        maxOfflineCashLimit.isAcceptableOrUnknown(
          data['max_offline_cash_limit']!,
          _maxOfflineCashLimitMeta,
        ),
      );
    }
    if (data.containsKey('max_offline_hours_limit')) {
      context.handle(
        _maxOfflineHoursLimitMeta,
        maxOfflineHoursLimit.isAcceptableOrUnknown(
          data['max_offline_hours_limit']!,
          _maxOfflineHoursLimitMeta,
        ),
      );
    }
    if (data.containsKey('has_pending_changes')) {
      context.handle(
        _hasPendingChangesMeta,
        hasPendingChanges.isAcceptableOrUnknown(
          data['has_pending_changes']!,
          _hasPendingChangesMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSessionConfig map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSessionConfig(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      stationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}station_id'],
      )!,
      stationName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}station_name'],
      )!,
      stationPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}station_phone'],
      )!,
      activeBillingCycleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_billing_cycle_id'],
      ),
      activeCycleName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_cycle_name'],
      ),
      activeLockedKwhPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_locked_kwh_price'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      userFullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_full_name'],
      )!,
      userRole: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_role'],
      )!,
      isUserActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_user_active'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      receiptCounter: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}receipt_counter'],
      )!,
      lastPulledAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_pulled_at_utc'],
      ),
      lastSyncedServerTimeUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_server_time_utc'],
      ),
      lastSyncedMonotonicMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_synced_monotonic_ms'],
      ),
      disconnectionThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}disconnection_threshold'],
      )!,
      maxOverdueWeeks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_overdue_weeks'],
      )!,
      maxOfflineCashLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_offline_cash_limit'],
      ),
      maxOfflineHoursLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_offline_hours_limit'],
      ),
      hasPendingChanges: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_pending_changes'],
      )!,
    );
  }

  @override
  $LocalSessionConfigsTable createAlias(String alias) {
    return $LocalSessionConfigsTable(attachedDatabase, alias);
  }
}

class LocalSessionConfig extends DataClass
    implements Insertable<LocalSessionConfig> {
  final int id;
  final int stationId;
  final String stationName;
  final String stationPhone;
  final int? activeBillingCycleId;
  final String? activeCycleName;
  final int activeLockedKwhPrice;
  final int userId;
  final String userFullName;
  final int userRole;
  final bool isUserActive;
  final String deviceId;
  final int receiptCounter;
  final DateTime? lastPulledAtUtc;
  final DateTime? lastSyncedServerTimeUtc;
  final int? lastSyncedMonotonicMs;
  final int disconnectionThreshold;
  final int maxOverdueWeeks;
  final int? maxOfflineCashLimit;
  final int? maxOfflineHoursLimit;
  final bool hasPendingChanges;
  const LocalSessionConfig({
    required this.id,
    required this.stationId,
    required this.stationName,
    required this.stationPhone,
    this.activeBillingCycleId,
    this.activeCycleName,
    required this.activeLockedKwhPrice,
    required this.userId,
    required this.userFullName,
    required this.userRole,
    required this.isUserActive,
    required this.deviceId,
    required this.receiptCounter,
    this.lastPulledAtUtc,
    this.lastSyncedServerTimeUtc,
    this.lastSyncedMonotonicMs,
    required this.disconnectionThreshold,
    required this.maxOverdueWeeks,
    this.maxOfflineCashLimit,
    this.maxOfflineHoursLimit,
    required this.hasPendingChanges,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['station_id'] = Variable<int>(stationId);
    map['station_name'] = Variable<String>(stationName);
    map['station_phone'] = Variable<String>(stationPhone);
    if (!nullToAbsent || activeBillingCycleId != null) {
      map['active_billing_cycle_id'] = Variable<int>(activeBillingCycleId);
    }
    if (!nullToAbsent || activeCycleName != null) {
      map['active_cycle_name'] = Variable<String>(activeCycleName);
    }
    map['active_locked_kwh_price'] = Variable<int>(activeLockedKwhPrice);
    map['user_id'] = Variable<int>(userId);
    map['user_full_name'] = Variable<String>(userFullName);
    map['user_role'] = Variable<int>(userRole);
    map['is_user_active'] = Variable<bool>(isUserActive);
    map['device_id'] = Variable<String>(deviceId);
    map['receipt_counter'] = Variable<int>(receiptCounter);
    if (!nullToAbsent || lastPulledAtUtc != null) {
      map['last_pulled_at_utc'] = Variable<DateTime>(lastPulledAtUtc);
    }
    if (!nullToAbsent || lastSyncedServerTimeUtc != null) {
      map['last_synced_server_time_utc'] = Variable<DateTime>(
        lastSyncedServerTimeUtc,
      );
    }
    if (!nullToAbsent || lastSyncedMonotonicMs != null) {
      map['last_synced_monotonic_ms'] = Variable<int>(lastSyncedMonotonicMs);
    }
    map['disconnection_threshold'] = Variable<int>(disconnectionThreshold);
    map['max_overdue_weeks'] = Variable<int>(maxOverdueWeeks);
    if (!nullToAbsent || maxOfflineCashLimit != null) {
      map['max_offline_cash_limit'] = Variable<int>(maxOfflineCashLimit);
    }
    if (!nullToAbsent || maxOfflineHoursLimit != null) {
      map['max_offline_hours_limit'] = Variable<int>(maxOfflineHoursLimit);
    }
    map['has_pending_changes'] = Variable<bool>(hasPendingChanges);
    return map;
  }

  LocalSessionConfigsCompanion toCompanion(bool nullToAbsent) {
    return LocalSessionConfigsCompanion(
      id: Value(id),
      stationId: Value(stationId),
      stationName: Value(stationName),
      stationPhone: Value(stationPhone),
      activeBillingCycleId: activeBillingCycleId == null && nullToAbsent
          ? const Value.absent()
          : Value(activeBillingCycleId),
      activeCycleName: activeCycleName == null && nullToAbsent
          ? const Value.absent()
          : Value(activeCycleName),
      activeLockedKwhPrice: Value(activeLockedKwhPrice),
      userId: Value(userId),
      userFullName: Value(userFullName),
      userRole: Value(userRole),
      isUserActive: Value(isUserActive),
      deviceId: Value(deviceId),
      receiptCounter: Value(receiptCounter),
      lastPulledAtUtc: lastPulledAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPulledAtUtc),
      lastSyncedServerTimeUtc: lastSyncedServerTimeUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedServerTimeUtc),
      lastSyncedMonotonicMs: lastSyncedMonotonicMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedMonotonicMs),
      disconnectionThreshold: Value(disconnectionThreshold),
      maxOverdueWeeks: Value(maxOverdueWeeks),
      maxOfflineCashLimit: maxOfflineCashLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(maxOfflineCashLimit),
      maxOfflineHoursLimit: maxOfflineHoursLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(maxOfflineHoursLimit),
      hasPendingChanges: Value(hasPendingChanges),
    );
  }

  factory LocalSessionConfig.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSessionConfig(
      id: serializer.fromJson<int>(json['id']),
      stationId: serializer.fromJson<int>(json['stationId']),
      stationName: serializer.fromJson<String>(json['stationName']),
      stationPhone: serializer.fromJson<String>(json['stationPhone']),
      activeBillingCycleId: serializer.fromJson<int?>(
        json['activeBillingCycleId'],
      ),
      activeCycleName: serializer.fromJson<String?>(json['activeCycleName']),
      activeLockedKwhPrice: serializer.fromJson<int>(
        json['activeLockedKwhPrice'],
      ),
      userId: serializer.fromJson<int>(json['userId']),
      userFullName: serializer.fromJson<String>(json['userFullName']),
      userRole: serializer.fromJson<int>(json['userRole']),
      isUserActive: serializer.fromJson<bool>(json['isUserActive']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      receiptCounter: serializer.fromJson<int>(json['receiptCounter']),
      lastPulledAtUtc: serializer.fromJson<DateTime?>(json['lastPulledAtUtc']),
      lastSyncedServerTimeUtc: serializer.fromJson<DateTime?>(
        json['lastSyncedServerTimeUtc'],
      ),
      lastSyncedMonotonicMs: serializer.fromJson<int?>(
        json['lastSyncedMonotonicMs'],
      ),
      disconnectionThreshold: serializer.fromJson<int>(
        json['disconnectionThreshold'],
      ),
      maxOverdueWeeks: serializer.fromJson<int>(json['maxOverdueWeeks']),
      maxOfflineCashLimit: serializer.fromJson<int?>(
        json['maxOfflineCashLimit'],
      ),
      maxOfflineHoursLimit: serializer.fromJson<int?>(
        json['maxOfflineHoursLimit'],
      ),
      hasPendingChanges: serializer.fromJson<bool>(json['hasPendingChanges']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'stationId': serializer.toJson<int>(stationId),
      'stationName': serializer.toJson<String>(stationName),
      'stationPhone': serializer.toJson<String>(stationPhone),
      'activeBillingCycleId': serializer.toJson<int?>(activeBillingCycleId),
      'activeCycleName': serializer.toJson<String?>(activeCycleName),
      'activeLockedKwhPrice': serializer.toJson<int>(activeLockedKwhPrice),
      'userId': serializer.toJson<int>(userId),
      'userFullName': serializer.toJson<String>(userFullName),
      'userRole': serializer.toJson<int>(userRole),
      'isUserActive': serializer.toJson<bool>(isUserActive),
      'deviceId': serializer.toJson<String>(deviceId),
      'receiptCounter': serializer.toJson<int>(receiptCounter),
      'lastPulledAtUtc': serializer.toJson<DateTime?>(lastPulledAtUtc),
      'lastSyncedServerTimeUtc': serializer.toJson<DateTime?>(
        lastSyncedServerTimeUtc,
      ),
      'lastSyncedMonotonicMs': serializer.toJson<int?>(lastSyncedMonotonicMs),
      'disconnectionThreshold': serializer.toJson<int>(disconnectionThreshold),
      'maxOverdueWeeks': serializer.toJson<int>(maxOverdueWeeks),
      'maxOfflineCashLimit': serializer.toJson<int?>(maxOfflineCashLimit),
      'maxOfflineHoursLimit': serializer.toJson<int?>(maxOfflineHoursLimit),
      'hasPendingChanges': serializer.toJson<bool>(hasPendingChanges),
    };
  }

  LocalSessionConfig copyWith({
    int? id,
    int? stationId,
    String? stationName,
    String? stationPhone,
    Value<int?> activeBillingCycleId = const Value.absent(),
    Value<String?> activeCycleName = const Value.absent(),
    int? activeLockedKwhPrice,
    int? userId,
    String? userFullName,
    int? userRole,
    bool? isUserActive,
    String? deviceId,
    int? receiptCounter,
    Value<DateTime?> lastPulledAtUtc = const Value.absent(),
    Value<DateTime?> lastSyncedServerTimeUtc = const Value.absent(),
    Value<int?> lastSyncedMonotonicMs = const Value.absent(),
    int? disconnectionThreshold,
    int? maxOverdueWeeks,
    Value<int?> maxOfflineCashLimit = const Value.absent(),
    Value<int?> maxOfflineHoursLimit = const Value.absent(),
    bool? hasPendingChanges,
  }) => LocalSessionConfig(
    id: id ?? this.id,
    stationId: stationId ?? this.stationId,
    stationName: stationName ?? this.stationName,
    stationPhone: stationPhone ?? this.stationPhone,
    activeBillingCycleId: activeBillingCycleId.present
        ? activeBillingCycleId.value
        : this.activeBillingCycleId,
    activeCycleName: activeCycleName.present
        ? activeCycleName.value
        : this.activeCycleName,
    activeLockedKwhPrice: activeLockedKwhPrice ?? this.activeLockedKwhPrice,
    userId: userId ?? this.userId,
    userFullName: userFullName ?? this.userFullName,
    userRole: userRole ?? this.userRole,
    isUserActive: isUserActive ?? this.isUserActive,
    deviceId: deviceId ?? this.deviceId,
    receiptCounter: receiptCounter ?? this.receiptCounter,
    lastPulledAtUtc: lastPulledAtUtc.present
        ? lastPulledAtUtc.value
        : this.lastPulledAtUtc,
    lastSyncedServerTimeUtc: lastSyncedServerTimeUtc.present
        ? lastSyncedServerTimeUtc.value
        : this.lastSyncedServerTimeUtc,
    lastSyncedMonotonicMs: lastSyncedMonotonicMs.present
        ? lastSyncedMonotonicMs.value
        : this.lastSyncedMonotonicMs,
    disconnectionThreshold:
        disconnectionThreshold ?? this.disconnectionThreshold,
    maxOverdueWeeks: maxOverdueWeeks ?? this.maxOverdueWeeks,
    maxOfflineCashLimit: maxOfflineCashLimit.present
        ? maxOfflineCashLimit.value
        : this.maxOfflineCashLimit,
    maxOfflineHoursLimit: maxOfflineHoursLimit.present
        ? maxOfflineHoursLimit.value
        : this.maxOfflineHoursLimit,
    hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
  );
  LocalSessionConfig copyWithCompanion(LocalSessionConfigsCompanion data) {
    return LocalSessionConfig(
      id: data.id.present ? data.id.value : this.id,
      stationId: data.stationId.present ? data.stationId.value : this.stationId,
      stationName: data.stationName.present
          ? data.stationName.value
          : this.stationName,
      stationPhone: data.stationPhone.present
          ? data.stationPhone.value
          : this.stationPhone,
      activeBillingCycleId: data.activeBillingCycleId.present
          ? data.activeBillingCycleId.value
          : this.activeBillingCycleId,
      activeCycleName: data.activeCycleName.present
          ? data.activeCycleName.value
          : this.activeCycleName,
      activeLockedKwhPrice: data.activeLockedKwhPrice.present
          ? data.activeLockedKwhPrice.value
          : this.activeLockedKwhPrice,
      userId: data.userId.present ? data.userId.value : this.userId,
      userFullName: data.userFullName.present
          ? data.userFullName.value
          : this.userFullName,
      userRole: data.userRole.present ? data.userRole.value : this.userRole,
      isUserActive: data.isUserActive.present
          ? data.isUserActive.value
          : this.isUserActive,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      receiptCounter: data.receiptCounter.present
          ? data.receiptCounter.value
          : this.receiptCounter,
      lastPulledAtUtc: data.lastPulledAtUtc.present
          ? data.lastPulledAtUtc.value
          : this.lastPulledAtUtc,
      lastSyncedServerTimeUtc: data.lastSyncedServerTimeUtc.present
          ? data.lastSyncedServerTimeUtc.value
          : this.lastSyncedServerTimeUtc,
      lastSyncedMonotonicMs: data.lastSyncedMonotonicMs.present
          ? data.lastSyncedMonotonicMs.value
          : this.lastSyncedMonotonicMs,
      disconnectionThreshold: data.disconnectionThreshold.present
          ? data.disconnectionThreshold.value
          : this.disconnectionThreshold,
      maxOverdueWeeks: data.maxOverdueWeeks.present
          ? data.maxOverdueWeeks.value
          : this.maxOverdueWeeks,
      maxOfflineCashLimit: data.maxOfflineCashLimit.present
          ? data.maxOfflineCashLimit.value
          : this.maxOfflineCashLimit,
      maxOfflineHoursLimit: data.maxOfflineHoursLimit.present
          ? data.maxOfflineHoursLimit.value
          : this.maxOfflineHoursLimit,
      hasPendingChanges: data.hasPendingChanges.present
          ? data.hasPendingChanges.value
          : this.hasPendingChanges,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSessionConfig(')
          ..write('id: $id, ')
          ..write('stationId: $stationId, ')
          ..write('stationName: $stationName, ')
          ..write('stationPhone: $stationPhone, ')
          ..write('activeBillingCycleId: $activeBillingCycleId, ')
          ..write('activeCycleName: $activeCycleName, ')
          ..write('activeLockedKwhPrice: $activeLockedKwhPrice, ')
          ..write('userId: $userId, ')
          ..write('userFullName: $userFullName, ')
          ..write('userRole: $userRole, ')
          ..write('isUserActive: $isUserActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('receiptCounter: $receiptCounter, ')
          ..write('lastPulledAtUtc: $lastPulledAtUtc, ')
          ..write('lastSyncedServerTimeUtc: $lastSyncedServerTimeUtc, ')
          ..write('lastSyncedMonotonicMs: $lastSyncedMonotonicMs, ')
          ..write('disconnectionThreshold: $disconnectionThreshold, ')
          ..write('maxOverdueWeeks: $maxOverdueWeeks, ')
          ..write('maxOfflineCashLimit: $maxOfflineCashLimit, ')
          ..write('maxOfflineHoursLimit: $maxOfflineHoursLimit, ')
          ..write('hasPendingChanges: $hasPendingChanges')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    stationId,
    stationName,
    stationPhone,
    activeBillingCycleId,
    activeCycleName,
    activeLockedKwhPrice,
    userId,
    userFullName,
    userRole,
    isUserActive,
    deviceId,
    receiptCounter,
    lastPulledAtUtc,
    lastSyncedServerTimeUtc,
    lastSyncedMonotonicMs,
    disconnectionThreshold,
    maxOverdueWeeks,
    maxOfflineCashLimit,
    maxOfflineHoursLimit,
    hasPendingChanges,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSessionConfig &&
          other.id == this.id &&
          other.stationId == this.stationId &&
          other.stationName == this.stationName &&
          other.stationPhone == this.stationPhone &&
          other.activeBillingCycleId == this.activeBillingCycleId &&
          other.activeCycleName == this.activeCycleName &&
          other.activeLockedKwhPrice == this.activeLockedKwhPrice &&
          other.userId == this.userId &&
          other.userFullName == this.userFullName &&
          other.userRole == this.userRole &&
          other.isUserActive == this.isUserActive &&
          other.deviceId == this.deviceId &&
          other.receiptCounter == this.receiptCounter &&
          other.lastPulledAtUtc == this.lastPulledAtUtc &&
          other.lastSyncedServerTimeUtc == this.lastSyncedServerTimeUtc &&
          other.lastSyncedMonotonicMs == this.lastSyncedMonotonicMs &&
          other.disconnectionThreshold == this.disconnectionThreshold &&
          other.maxOverdueWeeks == this.maxOverdueWeeks &&
          other.maxOfflineCashLimit == this.maxOfflineCashLimit &&
          other.maxOfflineHoursLimit == this.maxOfflineHoursLimit &&
          other.hasPendingChanges == this.hasPendingChanges);
}

class LocalSessionConfigsCompanion extends UpdateCompanion<LocalSessionConfig> {
  final Value<int> id;
  final Value<int> stationId;
  final Value<String> stationName;
  final Value<String> stationPhone;
  final Value<int?> activeBillingCycleId;
  final Value<String?> activeCycleName;
  final Value<int> activeLockedKwhPrice;
  final Value<int> userId;
  final Value<String> userFullName;
  final Value<int> userRole;
  final Value<bool> isUserActive;
  final Value<String> deviceId;
  final Value<int> receiptCounter;
  final Value<DateTime?> lastPulledAtUtc;
  final Value<DateTime?> lastSyncedServerTimeUtc;
  final Value<int?> lastSyncedMonotonicMs;
  final Value<int> disconnectionThreshold;
  final Value<int> maxOverdueWeeks;
  final Value<int?> maxOfflineCashLimit;
  final Value<int?> maxOfflineHoursLimit;
  final Value<bool> hasPendingChanges;
  const LocalSessionConfigsCompanion({
    this.id = const Value.absent(),
    this.stationId = const Value.absent(),
    this.stationName = const Value.absent(),
    this.stationPhone = const Value.absent(),
    this.activeBillingCycleId = const Value.absent(),
    this.activeCycleName = const Value.absent(),
    this.activeLockedKwhPrice = const Value.absent(),
    this.userId = const Value.absent(),
    this.userFullName = const Value.absent(),
    this.userRole = const Value.absent(),
    this.isUserActive = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.receiptCounter = const Value.absent(),
    this.lastPulledAtUtc = const Value.absent(),
    this.lastSyncedServerTimeUtc = const Value.absent(),
    this.lastSyncedMonotonicMs = const Value.absent(),
    this.disconnectionThreshold = const Value.absent(),
    this.maxOverdueWeeks = const Value.absent(),
    this.maxOfflineCashLimit = const Value.absent(),
    this.maxOfflineHoursLimit = const Value.absent(),
    this.hasPendingChanges = const Value.absent(),
  });
  LocalSessionConfigsCompanion.insert({
    this.id = const Value.absent(),
    required int stationId,
    required String stationName,
    required String stationPhone,
    this.activeBillingCycleId = const Value.absent(),
    this.activeCycleName = const Value.absent(),
    this.activeLockedKwhPrice = const Value.absent(),
    required int userId,
    required String userFullName,
    required int userRole,
    this.isUserActive = const Value.absent(),
    required String deviceId,
    this.receiptCounter = const Value.absent(),
    this.lastPulledAtUtc = const Value.absent(),
    this.lastSyncedServerTimeUtc = const Value.absent(),
    this.lastSyncedMonotonicMs = const Value.absent(),
    this.disconnectionThreshold = const Value.absent(),
    this.maxOverdueWeeks = const Value.absent(),
    this.maxOfflineCashLimit = const Value.absent(),
    this.maxOfflineHoursLimit = const Value.absent(),
    this.hasPendingChanges = const Value.absent(),
  }) : stationId = Value(stationId),
       stationName = Value(stationName),
       stationPhone = Value(stationPhone),
       userId = Value(userId),
       userFullName = Value(userFullName),
       userRole = Value(userRole),
       deviceId = Value(deviceId);
  static Insertable<LocalSessionConfig> custom({
    Expression<int>? id,
    Expression<int>? stationId,
    Expression<String>? stationName,
    Expression<String>? stationPhone,
    Expression<int>? activeBillingCycleId,
    Expression<String>? activeCycleName,
    Expression<int>? activeLockedKwhPrice,
    Expression<int>? userId,
    Expression<String>? userFullName,
    Expression<int>? userRole,
    Expression<bool>? isUserActive,
    Expression<String>? deviceId,
    Expression<int>? receiptCounter,
    Expression<DateTime>? lastPulledAtUtc,
    Expression<DateTime>? lastSyncedServerTimeUtc,
    Expression<int>? lastSyncedMonotonicMs,
    Expression<int>? disconnectionThreshold,
    Expression<int>? maxOverdueWeeks,
    Expression<int>? maxOfflineCashLimit,
    Expression<int>? maxOfflineHoursLimit,
    Expression<bool>? hasPendingChanges,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (stationId != null) 'station_id': stationId,
      if (stationName != null) 'station_name': stationName,
      if (stationPhone != null) 'station_phone': stationPhone,
      if (activeBillingCycleId != null)
        'active_billing_cycle_id': activeBillingCycleId,
      if (activeCycleName != null) 'active_cycle_name': activeCycleName,
      if (activeLockedKwhPrice != null)
        'active_locked_kwh_price': activeLockedKwhPrice,
      if (userId != null) 'user_id': userId,
      if (userFullName != null) 'user_full_name': userFullName,
      if (userRole != null) 'user_role': userRole,
      if (isUserActive != null) 'is_user_active': isUserActive,
      if (deviceId != null) 'device_id': deviceId,
      if (receiptCounter != null) 'receipt_counter': receiptCounter,
      if (lastPulledAtUtc != null) 'last_pulled_at_utc': lastPulledAtUtc,
      if (lastSyncedServerTimeUtc != null)
        'last_synced_server_time_utc': lastSyncedServerTimeUtc,
      if (lastSyncedMonotonicMs != null)
        'last_synced_monotonic_ms': lastSyncedMonotonicMs,
      if (disconnectionThreshold != null)
        'disconnection_threshold': disconnectionThreshold,
      if (maxOverdueWeeks != null) 'max_overdue_weeks': maxOverdueWeeks,
      if (maxOfflineCashLimit != null)
        'max_offline_cash_limit': maxOfflineCashLimit,
      if (maxOfflineHoursLimit != null)
        'max_offline_hours_limit': maxOfflineHoursLimit,
      if (hasPendingChanges != null) 'has_pending_changes': hasPendingChanges,
    });
  }

  LocalSessionConfigsCompanion copyWith({
    Value<int>? id,
    Value<int>? stationId,
    Value<String>? stationName,
    Value<String>? stationPhone,
    Value<int?>? activeBillingCycleId,
    Value<String?>? activeCycleName,
    Value<int>? activeLockedKwhPrice,
    Value<int>? userId,
    Value<String>? userFullName,
    Value<int>? userRole,
    Value<bool>? isUserActive,
    Value<String>? deviceId,
    Value<int>? receiptCounter,
    Value<DateTime?>? lastPulledAtUtc,
    Value<DateTime?>? lastSyncedServerTimeUtc,
    Value<int?>? lastSyncedMonotonicMs,
    Value<int>? disconnectionThreshold,
    Value<int>? maxOverdueWeeks,
    Value<int?>? maxOfflineCashLimit,
    Value<int?>? maxOfflineHoursLimit,
    Value<bool>? hasPendingChanges,
  }) {
    return LocalSessionConfigsCompanion(
      id: id ?? this.id,
      stationId: stationId ?? this.stationId,
      stationName: stationName ?? this.stationName,
      stationPhone: stationPhone ?? this.stationPhone,
      activeBillingCycleId: activeBillingCycleId ?? this.activeBillingCycleId,
      activeCycleName: activeCycleName ?? this.activeCycleName,
      activeLockedKwhPrice: activeLockedKwhPrice ?? this.activeLockedKwhPrice,
      userId: userId ?? this.userId,
      userFullName: userFullName ?? this.userFullName,
      userRole: userRole ?? this.userRole,
      isUserActive: isUserActive ?? this.isUserActive,
      deviceId: deviceId ?? this.deviceId,
      receiptCounter: receiptCounter ?? this.receiptCounter,
      lastPulledAtUtc: lastPulledAtUtc ?? this.lastPulledAtUtc,
      lastSyncedServerTimeUtc:
          lastSyncedServerTimeUtc ?? this.lastSyncedServerTimeUtc,
      lastSyncedMonotonicMs:
          lastSyncedMonotonicMs ?? this.lastSyncedMonotonicMs,
      disconnectionThreshold:
          disconnectionThreshold ?? this.disconnectionThreshold,
      maxOverdueWeeks: maxOverdueWeeks ?? this.maxOverdueWeeks,
      maxOfflineCashLimit: maxOfflineCashLimit ?? this.maxOfflineCashLimit,
      maxOfflineHoursLimit: maxOfflineHoursLimit ?? this.maxOfflineHoursLimit,
      hasPendingChanges: hasPendingChanges ?? this.hasPendingChanges,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (stationId.present) {
      map['station_id'] = Variable<int>(stationId.value);
    }
    if (stationName.present) {
      map['station_name'] = Variable<String>(stationName.value);
    }
    if (stationPhone.present) {
      map['station_phone'] = Variable<String>(stationPhone.value);
    }
    if (activeBillingCycleId.present) {
      map['active_billing_cycle_id'] = Variable<int>(
        activeBillingCycleId.value,
      );
    }
    if (activeCycleName.present) {
      map['active_cycle_name'] = Variable<String>(activeCycleName.value);
    }
    if (activeLockedKwhPrice.present) {
      map['active_locked_kwh_price'] = Variable<int>(
        activeLockedKwhPrice.value,
      );
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (userFullName.present) {
      map['user_full_name'] = Variable<String>(userFullName.value);
    }
    if (userRole.present) {
      map['user_role'] = Variable<int>(userRole.value);
    }
    if (isUserActive.present) {
      map['is_user_active'] = Variable<bool>(isUserActive.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (receiptCounter.present) {
      map['receipt_counter'] = Variable<int>(receiptCounter.value);
    }
    if (lastPulledAtUtc.present) {
      map['last_pulled_at_utc'] = Variable<DateTime>(lastPulledAtUtc.value);
    }
    if (lastSyncedServerTimeUtc.present) {
      map['last_synced_server_time_utc'] = Variable<DateTime>(
        lastSyncedServerTimeUtc.value,
      );
    }
    if (lastSyncedMonotonicMs.present) {
      map['last_synced_monotonic_ms'] = Variable<int>(
        lastSyncedMonotonicMs.value,
      );
    }
    if (disconnectionThreshold.present) {
      map['disconnection_threshold'] = Variable<int>(
        disconnectionThreshold.value,
      );
    }
    if (maxOverdueWeeks.present) {
      map['max_overdue_weeks'] = Variable<int>(maxOverdueWeeks.value);
    }
    if (maxOfflineCashLimit.present) {
      map['max_offline_cash_limit'] = Variable<int>(maxOfflineCashLimit.value);
    }
    if (maxOfflineHoursLimit.present) {
      map['max_offline_hours_limit'] = Variable<int>(
        maxOfflineHoursLimit.value,
      );
    }
    if (hasPendingChanges.present) {
      map['has_pending_changes'] = Variable<bool>(hasPendingChanges.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSessionConfigsCompanion(')
          ..write('id: $id, ')
          ..write('stationId: $stationId, ')
          ..write('stationName: $stationName, ')
          ..write('stationPhone: $stationPhone, ')
          ..write('activeBillingCycleId: $activeBillingCycleId, ')
          ..write('activeCycleName: $activeCycleName, ')
          ..write('activeLockedKwhPrice: $activeLockedKwhPrice, ')
          ..write('userId: $userId, ')
          ..write('userFullName: $userFullName, ')
          ..write('userRole: $userRole, ')
          ..write('isUserActive: $isUserActive, ')
          ..write('deviceId: $deviceId, ')
          ..write('receiptCounter: $receiptCounter, ')
          ..write('lastPulledAtUtc: $lastPulledAtUtc, ')
          ..write('lastSyncedServerTimeUtc: $lastSyncedServerTimeUtc, ')
          ..write('lastSyncedMonotonicMs: $lastSyncedMonotonicMs, ')
          ..write('disconnectionThreshold: $disconnectionThreshold, ')
          ..write('maxOverdueWeeks: $maxOverdueWeeks, ')
          ..write('maxOfflineCashLimit: $maxOfflineCashLimit, ')
          ..write('maxOfflineHoursLimit: $maxOfflineHoursLimit, ')
          ..write('hasPendingChanges: $hasPendingChanges')
          ..write(')'))
        .toString();
  }
}

class $LocalSubscriptionPlansTable extends LocalSubscriptionPlans
    with TableInfo<$LocalSubscriptionPlansTable, LocalSubscriptionPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSubscriptionPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _planTypeMeta = const VerificationMeta(
    'planType',
  );
  @override
  late final GeneratedColumn<int> planType = GeneratedColumn<int>(
    'plan_type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customKwhPriceMeta = const VerificationMeta(
    'customKwhPrice',
  );
  @override
  late final GeneratedColumn<int> customKwhPrice = GeneratedColumn<int>(
    'custom_kwh_price',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fixedWeeklyAmountMeta = const VerificationMeta(
    'fixedWeeklyAmount',
  );
  @override
  late final GeneratedColumn<int> fixedWeeklyAmount = GeneratedColumn<int>(
    'fixed_weekly_amount',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weeklyFixedFeeMeta = const VerificationMeta(
    'weeklyFixedFee',
  );
  @override
  late final GeneratedColumn<int> weeklyFixedFee = GeneratedColumn<int>(
    'weekly_fixed_fee',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _minimumChargeMeta = const VerificationMeta(
    'minimumCharge',
  );
  @override
  late final GeneratedColumn<int> minimumCharge = GeneratedColumn<int>(
    'minimum_charge',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discountAmountMeta = const VerificationMeta(
    'discountAmount',
  );
  @override
  late final GeneratedColumn<int> discountAmount = GeneratedColumn<int>(
    'discount_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    planType,
    customKwhPrice,
    fixedWeeklyAmount,
    weeklyFixedFee,
    minimumCharge,
    discountAmount,
    isDefault,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_subscription_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSubscriptionPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('plan_type')) {
      context.handle(
        _planTypeMeta,
        planType.isAcceptableOrUnknown(data['plan_type']!, _planTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_planTypeMeta);
    }
    if (data.containsKey('custom_kwh_price')) {
      context.handle(
        _customKwhPriceMeta,
        customKwhPrice.isAcceptableOrUnknown(
          data['custom_kwh_price']!,
          _customKwhPriceMeta,
        ),
      );
    }
    if (data.containsKey('fixed_weekly_amount')) {
      context.handle(
        _fixedWeeklyAmountMeta,
        fixedWeeklyAmount.isAcceptableOrUnknown(
          data['fixed_weekly_amount']!,
          _fixedWeeklyAmountMeta,
        ),
      );
    }
    if (data.containsKey('weekly_fixed_fee')) {
      context.handle(
        _weeklyFixedFeeMeta,
        weeklyFixedFee.isAcceptableOrUnknown(
          data['weekly_fixed_fee']!,
          _weeklyFixedFeeMeta,
        ),
      );
    }
    if (data.containsKey('minimum_charge')) {
      context.handle(
        _minimumChargeMeta,
        minimumCharge.isAcceptableOrUnknown(
          data['minimum_charge']!,
          _minimumChargeMeta,
        ),
      );
    }
    if (data.containsKey('discount_amount')) {
      context.handle(
        _discountAmountMeta,
        discountAmount.isAcceptableOrUnknown(
          data['discount_amount']!,
          _discountAmountMeta,
        ),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSubscriptionPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSubscriptionPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      planType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}plan_type'],
      )!,
      customKwhPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}custom_kwh_price'],
      ),
      fixedWeeklyAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fixed_weekly_amount'],
      ),
      weeklyFixedFee: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekly_fixed_fee'],
      )!,
      minimumCharge: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}minimum_charge'],
      )!,
      discountAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_amount'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $LocalSubscriptionPlansTable createAlias(String alias) {
    return $LocalSubscriptionPlansTable(attachedDatabase, alias);
  }
}

class LocalSubscriptionPlan extends DataClass
    implements Insertable<LocalSubscriptionPlan> {
  final int id;
  final String name;
  final int planType;
  final int? customKwhPrice;
  final int? fixedWeeklyAmount;
  final int weeklyFixedFee;
  final int minimumCharge;
  final int discountAmount;
  final bool isDefault;
  final bool isActive;
  const LocalSubscriptionPlan({
    required this.id,
    required this.name,
    required this.planType,
    this.customKwhPrice,
    this.fixedWeeklyAmount,
    required this.weeklyFixedFee,
    required this.minimumCharge,
    required this.discountAmount,
    required this.isDefault,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['plan_type'] = Variable<int>(planType);
    if (!nullToAbsent || customKwhPrice != null) {
      map['custom_kwh_price'] = Variable<int>(customKwhPrice);
    }
    if (!nullToAbsent || fixedWeeklyAmount != null) {
      map['fixed_weekly_amount'] = Variable<int>(fixedWeeklyAmount);
    }
    map['weekly_fixed_fee'] = Variable<int>(weeklyFixedFee);
    map['minimum_charge'] = Variable<int>(minimumCharge);
    map['discount_amount'] = Variable<int>(discountAmount);
    map['is_default'] = Variable<bool>(isDefault);
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  LocalSubscriptionPlansCompanion toCompanion(bool nullToAbsent) {
    return LocalSubscriptionPlansCompanion(
      id: Value(id),
      name: Value(name),
      planType: Value(planType),
      customKwhPrice: customKwhPrice == null && nullToAbsent
          ? const Value.absent()
          : Value(customKwhPrice),
      fixedWeeklyAmount: fixedWeeklyAmount == null && nullToAbsent
          ? const Value.absent()
          : Value(fixedWeeklyAmount),
      weeklyFixedFee: Value(weeklyFixedFee),
      minimumCharge: Value(minimumCharge),
      discountAmount: Value(discountAmount),
      isDefault: Value(isDefault),
      isActive: Value(isActive),
    );
  }

  factory LocalSubscriptionPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSubscriptionPlan(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      planType: serializer.fromJson<int>(json['planType']),
      customKwhPrice: serializer.fromJson<int?>(json['customKwhPrice']),
      fixedWeeklyAmount: serializer.fromJson<int?>(json['fixedWeeklyAmount']),
      weeklyFixedFee: serializer.fromJson<int>(json['weeklyFixedFee']),
      minimumCharge: serializer.fromJson<int>(json['minimumCharge']),
      discountAmount: serializer.fromJson<int>(json['discountAmount']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'planType': serializer.toJson<int>(planType),
      'customKwhPrice': serializer.toJson<int?>(customKwhPrice),
      'fixedWeeklyAmount': serializer.toJson<int?>(fixedWeeklyAmount),
      'weeklyFixedFee': serializer.toJson<int>(weeklyFixedFee),
      'minimumCharge': serializer.toJson<int>(minimumCharge),
      'discountAmount': serializer.toJson<int>(discountAmount),
      'isDefault': serializer.toJson<bool>(isDefault),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  LocalSubscriptionPlan copyWith({
    int? id,
    String? name,
    int? planType,
    Value<int?> customKwhPrice = const Value.absent(),
    Value<int?> fixedWeeklyAmount = const Value.absent(),
    int? weeklyFixedFee,
    int? minimumCharge,
    int? discountAmount,
    bool? isDefault,
    bool? isActive,
  }) => LocalSubscriptionPlan(
    id: id ?? this.id,
    name: name ?? this.name,
    planType: planType ?? this.planType,
    customKwhPrice: customKwhPrice.present
        ? customKwhPrice.value
        : this.customKwhPrice,
    fixedWeeklyAmount: fixedWeeklyAmount.present
        ? fixedWeeklyAmount.value
        : this.fixedWeeklyAmount,
    weeklyFixedFee: weeklyFixedFee ?? this.weeklyFixedFee,
    minimumCharge: minimumCharge ?? this.minimumCharge,
    discountAmount: discountAmount ?? this.discountAmount,
    isDefault: isDefault ?? this.isDefault,
    isActive: isActive ?? this.isActive,
  );
  LocalSubscriptionPlan copyWithCompanion(
    LocalSubscriptionPlansCompanion data,
  ) {
    return LocalSubscriptionPlan(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      planType: data.planType.present ? data.planType.value : this.planType,
      customKwhPrice: data.customKwhPrice.present
          ? data.customKwhPrice.value
          : this.customKwhPrice,
      fixedWeeklyAmount: data.fixedWeeklyAmount.present
          ? data.fixedWeeklyAmount.value
          : this.fixedWeeklyAmount,
      weeklyFixedFee: data.weeklyFixedFee.present
          ? data.weeklyFixedFee.value
          : this.weeklyFixedFee,
      minimumCharge: data.minimumCharge.present
          ? data.minimumCharge.value
          : this.minimumCharge,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSubscriptionPlan(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('planType: $planType, ')
          ..write('customKwhPrice: $customKwhPrice, ')
          ..write('fixedWeeklyAmount: $fixedWeeklyAmount, ')
          ..write('weeklyFixedFee: $weeklyFixedFee, ')
          ..write('minimumCharge: $minimumCharge, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('isDefault: $isDefault, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    planType,
    customKwhPrice,
    fixedWeeklyAmount,
    weeklyFixedFee,
    minimumCharge,
    discountAmount,
    isDefault,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSubscriptionPlan &&
          other.id == this.id &&
          other.name == this.name &&
          other.planType == this.planType &&
          other.customKwhPrice == this.customKwhPrice &&
          other.fixedWeeklyAmount == this.fixedWeeklyAmount &&
          other.weeklyFixedFee == this.weeklyFixedFee &&
          other.minimumCharge == this.minimumCharge &&
          other.discountAmount == this.discountAmount &&
          other.isDefault == this.isDefault &&
          other.isActive == this.isActive);
}

class LocalSubscriptionPlansCompanion
    extends UpdateCompanion<LocalSubscriptionPlan> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> planType;
  final Value<int?> customKwhPrice;
  final Value<int?> fixedWeeklyAmount;
  final Value<int> weeklyFixedFee;
  final Value<int> minimumCharge;
  final Value<int> discountAmount;
  final Value<bool> isDefault;
  final Value<bool> isActive;
  const LocalSubscriptionPlansCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.planType = const Value.absent(),
    this.customKwhPrice = const Value.absent(),
    this.fixedWeeklyAmount = const Value.absent(),
    this.weeklyFixedFee = const Value.absent(),
    this.minimumCharge = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  LocalSubscriptionPlansCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int planType,
    this.customKwhPrice = const Value.absent(),
    this.fixedWeeklyAmount = const Value.absent(),
    this.weeklyFixedFee = const Value.absent(),
    this.minimumCharge = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : name = Value(name),
       planType = Value(planType);
  static Insertable<LocalSubscriptionPlan> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? planType,
    Expression<int>? customKwhPrice,
    Expression<int>? fixedWeeklyAmount,
    Expression<int>? weeklyFixedFee,
    Expression<int>? minimumCharge,
    Expression<int>? discountAmount,
    Expression<bool>? isDefault,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (planType != null) 'plan_type': planType,
      if (customKwhPrice != null) 'custom_kwh_price': customKwhPrice,
      if (fixedWeeklyAmount != null) 'fixed_weekly_amount': fixedWeeklyAmount,
      if (weeklyFixedFee != null) 'weekly_fixed_fee': weeklyFixedFee,
      if (minimumCharge != null) 'minimum_charge': minimumCharge,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (isDefault != null) 'is_default': isDefault,
      if (isActive != null) 'is_active': isActive,
    });
  }

  LocalSubscriptionPlansCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? planType,
    Value<int?>? customKwhPrice,
    Value<int?>? fixedWeeklyAmount,
    Value<int>? weeklyFixedFee,
    Value<int>? minimumCharge,
    Value<int>? discountAmount,
    Value<bool>? isDefault,
    Value<bool>? isActive,
  }) {
    return LocalSubscriptionPlansCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      planType: planType ?? this.planType,
      customKwhPrice: customKwhPrice ?? this.customKwhPrice,
      fixedWeeklyAmount: fixedWeeklyAmount ?? this.fixedWeeklyAmount,
      weeklyFixedFee: weeklyFixedFee ?? this.weeklyFixedFee,
      minimumCharge: minimumCharge ?? this.minimumCharge,
      discountAmount: discountAmount ?? this.discountAmount,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (planType.present) {
      map['plan_type'] = Variable<int>(planType.value);
    }
    if (customKwhPrice.present) {
      map['custom_kwh_price'] = Variable<int>(customKwhPrice.value);
    }
    if (fixedWeeklyAmount.present) {
      map['fixed_weekly_amount'] = Variable<int>(fixedWeeklyAmount.value);
    }
    if (weeklyFixedFee.present) {
      map['weekly_fixed_fee'] = Variable<int>(weeklyFixedFee.value);
    }
    if (minimumCharge.present) {
      map['minimum_charge'] = Variable<int>(minimumCharge.value);
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<int>(discountAmount.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSubscriptionPlansCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('planType: $planType, ')
          ..write('customKwhPrice: $customKwhPrice, ')
          ..write('fixedWeeklyAmount: $fixedWeeklyAmount, ')
          ..write('weeklyFixedFee: $weeklyFixedFee, ')
          ..write('minimumCharge: $minimumCharge, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('isDefault: $isDefault, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $LocalSubscribersTable extends LocalSubscribers
    with TableInfo<$LocalSubscribersTable, LocalSubscriber> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSubscribersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  @override
  late final GeneratedColumn<int> zoneId = GeneratedColumn<int>(
    'zone_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zoneNameMeta = const VerificationMeta(
    'zoneName',
  );
  @override
  late final GeneratedColumn<String> zoneName = GeneratedColumn<String>(
    'zone_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _subscriptionPlanIdMeta =
      const VerificationMeta('subscriptionPlanId');
  @override
  late final GeneratedColumn<int> subscriptionPlanId = GeneratedColumn<int>(
    'subscription_plan_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeSequenceMeta = const VerificationMeta(
    'routeSequence',
  );
  @override
  late final GeneratedColumn<int> routeSequence = GeneratedColumn<int>(
    'route_sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _normalizedNameMeta = const VerificationMeta(
    'normalizedName',
  );
  @override
  late final GeneratedColumn<String> normalizedName = GeneratedColumn<String>(
    'normalized_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previousPhoneMeta = const VerificationMeta(
    'previousPhone',
  );
  @override
  late final GeneratedColumn<String> previousPhone = GeneratedColumn<String>(
    'previous_phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneUpdatedAtUtcMeta = const VerificationMeta(
    'phoneUpdatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> phoneUpdatedAtUtc =
      GeneratedColumn<DateTime>(
        'phone_updated_at_utc',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _meterNumberMeta = const VerificationMeta(
    'meterNumber',
  );
  @override
  late final GeneratedColumn<String> meterNumber = GeneratedColumn<String>(
    'meter_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastMeterReadingMeta = const VerificationMeta(
    'lastMeterReading',
  );
  @override
  late final GeneratedColumn<double> lastMeterReading = GeneratedColumn<double>(
    'last_meter_reading',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cachedBalanceMeta = const VerificationMeta(
    'cachedBalance',
  );
  @override
  late final GeneratedColumn<int> cachedBalance = GeneratedColumn<int>(
    'cached_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serviceStatusMeta = const VerificationMeta(
    'serviceStatus',
  );
  @override
  late final GeneratedColumn<int> serviceStatus = GeneratedColumn<int>(
    'service_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtUtcMeta = const VerificationMeta(
    'updatedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAtUtc = GeneratedColumn<DateTime>(
    'updated_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    zoneId,
    zoneName,
    subscriptionPlanId,
    routeSequence,
    fullName,
    normalizedName,
    phone,
    previousPhone,
    phoneUpdatedAtUtc,
    meterNumber,
    lastMeterReading,
    cachedBalance,
    serviceStatus,
    updatedAtUtc,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_subscribers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSubscriber> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('zone_name')) {
      context.handle(
        _zoneNameMeta,
        zoneName.isAcceptableOrUnknown(data['zone_name']!, _zoneNameMeta),
      );
    }
    if (data.containsKey('subscription_plan_id')) {
      context.handle(
        _subscriptionPlanIdMeta,
        subscriptionPlanId.isAcceptableOrUnknown(
          data['subscription_plan_id']!,
          _subscriptionPlanIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriptionPlanIdMeta);
    }
    if (data.containsKey('route_sequence')) {
      context.handle(
        _routeSequenceMeta,
        routeSequence.isAcceptableOrUnknown(
          data['route_sequence']!,
          _routeSequenceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_routeSequenceMeta);
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('normalized_name')) {
      context.handle(
        _normalizedNameMeta,
        normalizedName.isAcceptableOrUnknown(
          data['normalized_name']!,
          _normalizedNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_normalizedNameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('previous_phone')) {
      context.handle(
        _previousPhoneMeta,
        previousPhone.isAcceptableOrUnknown(
          data['previous_phone']!,
          _previousPhoneMeta,
        ),
      );
    }
    if (data.containsKey('phone_updated_at_utc')) {
      context.handle(
        _phoneUpdatedAtUtcMeta,
        phoneUpdatedAtUtc.isAcceptableOrUnknown(
          data['phone_updated_at_utc']!,
          _phoneUpdatedAtUtcMeta,
        ),
      );
    }
    if (data.containsKey('meter_number')) {
      context.handle(
        _meterNumberMeta,
        meterNumber.isAcceptableOrUnknown(
          data['meter_number']!,
          _meterNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_meterNumberMeta);
    }
    if (data.containsKey('last_meter_reading')) {
      context.handle(
        _lastMeterReadingMeta,
        lastMeterReading.isAcceptableOrUnknown(
          data['last_meter_reading']!,
          _lastMeterReadingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastMeterReadingMeta);
    }
    if (data.containsKey('cached_balance')) {
      context.handle(
        _cachedBalanceMeta,
        cachedBalance.isAcceptableOrUnknown(
          data['cached_balance']!,
          _cachedBalanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cachedBalanceMeta);
    }
    if (data.containsKey('service_status')) {
      context.handle(
        _serviceStatusMeta,
        serviceStatus.isAcceptableOrUnknown(
          data['service_status']!,
          _serviceStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serviceStatusMeta);
    }
    if (data.containsKey('updated_at_utc')) {
      context.handle(
        _updatedAtUtcMeta,
        updatedAtUtc.isAcceptableOrUnknown(
          data['updated_at_utc']!,
          _updatedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtUtcMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSubscriber map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSubscriber(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}zone_id'],
      )!,
      zoneName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_name'],
      )!,
      subscriptionPlanId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscription_plan_id'],
      )!,
      routeSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}route_sequence'],
      )!,
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      normalizedName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}normalized_name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      previousPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_phone'],
      ),
      phoneUpdatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}phone_updated_at_utc'],
      ),
      meterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meter_number'],
      )!,
      lastMeterReading: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}last_meter_reading'],
      )!,
      cachedBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cached_balance'],
      )!,
      serviceStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}service_status'],
      )!,
      updatedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at_utc'],
      )!,
    );
  }

  @override
  $LocalSubscribersTable createAlias(String alias) {
    return $LocalSubscribersTable(attachedDatabase, alias);
  }
}

class LocalSubscriber extends DataClass implements Insertable<LocalSubscriber> {
  final int id;
  final int zoneId;
  final String zoneName;
  final int subscriptionPlanId;
  final int routeSequence;
  final String fullName;
  final String normalizedName;
  final String phone;
  final String? previousPhone;
  final DateTime? phoneUpdatedAtUtc;
  final String meterNumber;
  final double lastMeterReading;
  final int cachedBalance;
  final int serviceStatus;
  final DateTime updatedAtUtc;
  const LocalSubscriber({
    required this.id,
    required this.zoneId,
    required this.zoneName,
    required this.subscriptionPlanId,
    required this.routeSequence,
    required this.fullName,
    required this.normalizedName,
    required this.phone,
    this.previousPhone,
    this.phoneUpdatedAtUtc,
    required this.meterNumber,
    required this.lastMeterReading,
    required this.cachedBalance,
    required this.serviceStatus,
    required this.updatedAtUtc,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['zone_id'] = Variable<int>(zoneId);
    map['zone_name'] = Variable<String>(zoneName);
    map['subscription_plan_id'] = Variable<int>(subscriptionPlanId);
    map['route_sequence'] = Variable<int>(routeSequence);
    map['full_name'] = Variable<String>(fullName);
    map['normalized_name'] = Variable<String>(normalizedName);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || previousPhone != null) {
      map['previous_phone'] = Variable<String>(previousPhone);
    }
    if (!nullToAbsent || phoneUpdatedAtUtc != null) {
      map['phone_updated_at_utc'] = Variable<DateTime>(phoneUpdatedAtUtc);
    }
    map['meter_number'] = Variable<String>(meterNumber);
    map['last_meter_reading'] = Variable<double>(lastMeterReading);
    map['cached_balance'] = Variable<int>(cachedBalance);
    map['service_status'] = Variable<int>(serviceStatus);
    map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc);
    return map;
  }

  LocalSubscribersCompanion toCompanion(bool nullToAbsent) {
    return LocalSubscribersCompanion(
      id: Value(id),
      zoneId: Value(zoneId),
      zoneName: Value(zoneName),
      subscriptionPlanId: Value(subscriptionPlanId),
      routeSequence: Value(routeSequence),
      fullName: Value(fullName),
      normalizedName: Value(normalizedName),
      phone: Value(phone),
      previousPhone: previousPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(previousPhone),
      phoneUpdatedAtUtc: phoneUpdatedAtUtc == null && nullToAbsent
          ? const Value.absent()
          : Value(phoneUpdatedAtUtc),
      meterNumber: Value(meterNumber),
      lastMeterReading: Value(lastMeterReading),
      cachedBalance: Value(cachedBalance),
      serviceStatus: Value(serviceStatus),
      updatedAtUtc: Value(updatedAtUtc),
    );
  }

  factory LocalSubscriber.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSubscriber(
      id: serializer.fromJson<int>(json['id']),
      zoneId: serializer.fromJson<int>(json['zoneId']),
      zoneName: serializer.fromJson<String>(json['zoneName']),
      subscriptionPlanId: serializer.fromJson<int>(json['subscriptionPlanId']),
      routeSequence: serializer.fromJson<int>(json['routeSequence']),
      fullName: serializer.fromJson<String>(json['fullName']),
      normalizedName: serializer.fromJson<String>(json['normalizedName']),
      phone: serializer.fromJson<String>(json['phone']),
      previousPhone: serializer.fromJson<String?>(json['previousPhone']),
      phoneUpdatedAtUtc: serializer.fromJson<DateTime?>(
        json['phoneUpdatedAtUtc'],
      ),
      meterNumber: serializer.fromJson<String>(json['meterNumber']),
      lastMeterReading: serializer.fromJson<double>(json['lastMeterReading']),
      cachedBalance: serializer.fromJson<int>(json['cachedBalance']),
      serviceStatus: serializer.fromJson<int>(json['serviceStatus']),
      updatedAtUtc: serializer.fromJson<DateTime>(json['updatedAtUtc']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'zoneId': serializer.toJson<int>(zoneId),
      'zoneName': serializer.toJson<String>(zoneName),
      'subscriptionPlanId': serializer.toJson<int>(subscriptionPlanId),
      'routeSequence': serializer.toJson<int>(routeSequence),
      'fullName': serializer.toJson<String>(fullName),
      'normalizedName': serializer.toJson<String>(normalizedName),
      'phone': serializer.toJson<String>(phone),
      'previousPhone': serializer.toJson<String?>(previousPhone),
      'phoneUpdatedAtUtc': serializer.toJson<DateTime?>(phoneUpdatedAtUtc),
      'meterNumber': serializer.toJson<String>(meterNumber),
      'lastMeterReading': serializer.toJson<double>(lastMeterReading),
      'cachedBalance': serializer.toJson<int>(cachedBalance),
      'serviceStatus': serializer.toJson<int>(serviceStatus),
      'updatedAtUtc': serializer.toJson<DateTime>(updatedAtUtc),
    };
  }

  LocalSubscriber copyWith({
    int? id,
    int? zoneId,
    String? zoneName,
    int? subscriptionPlanId,
    int? routeSequence,
    String? fullName,
    String? normalizedName,
    String? phone,
    Value<String?> previousPhone = const Value.absent(),
    Value<DateTime?> phoneUpdatedAtUtc = const Value.absent(),
    String? meterNumber,
    double? lastMeterReading,
    int? cachedBalance,
    int? serviceStatus,
    DateTime? updatedAtUtc,
  }) => LocalSubscriber(
    id: id ?? this.id,
    zoneId: zoneId ?? this.zoneId,
    zoneName: zoneName ?? this.zoneName,
    subscriptionPlanId: subscriptionPlanId ?? this.subscriptionPlanId,
    routeSequence: routeSequence ?? this.routeSequence,
    fullName: fullName ?? this.fullName,
    normalizedName: normalizedName ?? this.normalizedName,
    phone: phone ?? this.phone,
    previousPhone: previousPhone.present
        ? previousPhone.value
        : this.previousPhone,
    phoneUpdatedAtUtc: phoneUpdatedAtUtc.present
        ? phoneUpdatedAtUtc.value
        : this.phoneUpdatedAtUtc,
    meterNumber: meterNumber ?? this.meterNumber,
    lastMeterReading: lastMeterReading ?? this.lastMeterReading,
    cachedBalance: cachedBalance ?? this.cachedBalance,
    serviceStatus: serviceStatus ?? this.serviceStatus,
    updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
  );
  LocalSubscriber copyWithCompanion(LocalSubscribersCompanion data) {
    return LocalSubscriber(
      id: data.id.present ? data.id.value : this.id,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      zoneName: data.zoneName.present ? data.zoneName.value : this.zoneName,
      subscriptionPlanId: data.subscriptionPlanId.present
          ? data.subscriptionPlanId.value
          : this.subscriptionPlanId,
      routeSequence: data.routeSequence.present
          ? data.routeSequence.value
          : this.routeSequence,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      normalizedName: data.normalizedName.present
          ? data.normalizedName.value
          : this.normalizedName,
      phone: data.phone.present ? data.phone.value : this.phone,
      previousPhone: data.previousPhone.present
          ? data.previousPhone.value
          : this.previousPhone,
      phoneUpdatedAtUtc: data.phoneUpdatedAtUtc.present
          ? data.phoneUpdatedAtUtc.value
          : this.phoneUpdatedAtUtc,
      meterNumber: data.meterNumber.present
          ? data.meterNumber.value
          : this.meterNumber,
      lastMeterReading: data.lastMeterReading.present
          ? data.lastMeterReading.value
          : this.lastMeterReading,
      cachedBalance: data.cachedBalance.present
          ? data.cachedBalance.value
          : this.cachedBalance,
      serviceStatus: data.serviceStatus.present
          ? data.serviceStatus.value
          : this.serviceStatus,
      updatedAtUtc: data.updatedAtUtc.present
          ? data.updatedAtUtc.value
          : this.updatedAtUtc,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSubscriber(')
          ..write('id: $id, ')
          ..write('zoneId: $zoneId, ')
          ..write('zoneName: $zoneName, ')
          ..write('subscriptionPlanId: $subscriptionPlanId, ')
          ..write('routeSequence: $routeSequence, ')
          ..write('fullName: $fullName, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('phone: $phone, ')
          ..write('previousPhone: $previousPhone, ')
          ..write('phoneUpdatedAtUtc: $phoneUpdatedAtUtc, ')
          ..write('meterNumber: $meterNumber, ')
          ..write('lastMeterReading: $lastMeterReading, ')
          ..write('cachedBalance: $cachedBalance, ')
          ..write('serviceStatus: $serviceStatus, ')
          ..write('updatedAtUtc: $updatedAtUtc')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    zoneId,
    zoneName,
    subscriptionPlanId,
    routeSequence,
    fullName,
    normalizedName,
    phone,
    previousPhone,
    phoneUpdatedAtUtc,
    meterNumber,
    lastMeterReading,
    cachedBalance,
    serviceStatus,
    updatedAtUtc,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSubscriber &&
          other.id == this.id &&
          other.zoneId == this.zoneId &&
          other.zoneName == this.zoneName &&
          other.subscriptionPlanId == this.subscriptionPlanId &&
          other.routeSequence == this.routeSequence &&
          other.fullName == this.fullName &&
          other.normalizedName == this.normalizedName &&
          other.phone == this.phone &&
          other.previousPhone == this.previousPhone &&
          other.phoneUpdatedAtUtc == this.phoneUpdatedAtUtc &&
          other.meterNumber == this.meterNumber &&
          other.lastMeterReading == this.lastMeterReading &&
          other.cachedBalance == this.cachedBalance &&
          other.serviceStatus == this.serviceStatus &&
          other.updatedAtUtc == this.updatedAtUtc);
}

class LocalSubscribersCompanion extends UpdateCompanion<LocalSubscriber> {
  final Value<int> id;
  final Value<int> zoneId;
  final Value<String> zoneName;
  final Value<int> subscriptionPlanId;
  final Value<int> routeSequence;
  final Value<String> fullName;
  final Value<String> normalizedName;
  final Value<String> phone;
  final Value<String?> previousPhone;
  final Value<DateTime?> phoneUpdatedAtUtc;
  final Value<String> meterNumber;
  final Value<double> lastMeterReading;
  final Value<int> cachedBalance;
  final Value<int> serviceStatus;
  final Value<DateTime> updatedAtUtc;
  const LocalSubscribersCompanion({
    this.id = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.zoneName = const Value.absent(),
    this.subscriptionPlanId = const Value.absent(),
    this.routeSequence = const Value.absent(),
    this.fullName = const Value.absent(),
    this.normalizedName = const Value.absent(),
    this.phone = const Value.absent(),
    this.previousPhone = const Value.absent(),
    this.phoneUpdatedAtUtc = const Value.absent(),
    this.meterNumber = const Value.absent(),
    this.lastMeterReading = const Value.absent(),
    this.cachedBalance = const Value.absent(),
    this.serviceStatus = const Value.absent(),
    this.updatedAtUtc = const Value.absent(),
  });
  LocalSubscribersCompanion.insert({
    this.id = const Value.absent(),
    required int zoneId,
    this.zoneName = const Value.absent(),
    required int subscriptionPlanId,
    required int routeSequence,
    required String fullName,
    required String normalizedName,
    required String phone,
    this.previousPhone = const Value.absent(),
    this.phoneUpdatedAtUtc = const Value.absent(),
    required String meterNumber,
    required double lastMeterReading,
    required int cachedBalance,
    required int serviceStatus,
    required DateTime updatedAtUtc,
  }) : zoneId = Value(zoneId),
       subscriptionPlanId = Value(subscriptionPlanId),
       routeSequence = Value(routeSequence),
       fullName = Value(fullName),
       normalizedName = Value(normalizedName),
       phone = Value(phone),
       meterNumber = Value(meterNumber),
       lastMeterReading = Value(lastMeterReading),
       cachedBalance = Value(cachedBalance),
       serviceStatus = Value(serviceStatus),
       updatedAtUtc = Value(updatedAtUtc);
  static Insertable<LocalSubscriber> custom({
    Expression<int>? id,
    Expression<int>? zoneId,
    Expression<String>? zoneName,
    Expression<int>? subscriptionPlanId,
    Expression<int>? routeSequence,
    Expression<String>? fullName,
    Expression<String>? normalizedName,
    Expression<String>? phone,
    Expression<String>? previousPhone,
    Expression<DateTime>? phoneUpdatedAtUtc,
    Expression<String>? meterNumber,
    Expression<double>? lastMeterReading,
    Expression<int>? cachedBalance,
    Expression<int>? serviceStatus,
    Expression<DateTime>? updatedAtUtc,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (zoneId != null) 'zone_id': zoneId,
      if (zoneName != null) 'zone_name': zoneName,
      if (subscriptionPlanId != null)
        'subscription_plan_id': subscriptionPlanId,
      if (routeSequence != null) 'route_sequence': routeSequence,
      if (fullName != null) 'full_name': fullName,
      if (normalizedName != null) 'normalized_name': normalizedName,
      if (phone != null) 'phone': phone,
      if (previousPhone != null) 'previous_phone': previousPhone,
      if (phoneUpdatedAtUtc != null) 'phone_updated_at_utc': phoneUpdatedAtUtc,
      if (meterNumber != null) 'meter_number': meterNumber,
      if (lastMeterReading != null) 'last_meter_reading': lastMeterReading,
      if (cachedBalance != null) 'cached_balance': cachedBalance,
      if (serviceStatus != null) 'service_status': serviceStatus,
      if (updatedAtUtc != null) 'updated_at_utc': updatedAtUtc,
    });
  }

  LocalSubscribersCompanion copyWith({
    Value<int>? id,
    Value<int>? zoneId,
    Value<String>? zoneName,
    Value<int>? subscriptionPlanId,
    Value<int>? routeSequence,
    Value<String>? fullName,
    Value<String>? normalizedName,
    Value<String>? phone,
    Value<String?>? previousPhone,
    Value<DateTime?>? phoneUpdatedAtUtc,
    Value<String>? meterNumber,
    Value<double>? lastMeterReading,
    Value<int>? cachedBalance,
    Value<int>? serviceStatus,
    Value<DateTime>? updatedAtUtc,
  }) {
    return LocalSubscribersCompanion(
      id: id ?? this.id,
      zoneId: zoneId ?? this.zoneId,
      zoneName: zoneName ?? this.zoneName,
      subscriptionPlanId: subscriptionPlanId ?? this.subscriptionPlanId,
      routeSequence: routeSequence ?? this.routeSequence,
      fullName: fullName ?? this.fullName,
      normalizedName: normalizedName ?? this.normalizedName,
      phone: phone ?? this.phone,
      previousPhone: previousPhone ?? this.previousPhone,
      phoneUpdatedAtUtc: phoneUpdatedAtUtc ?? this.phoneUpdatedAtUtc,
      meterNumber: meterNumber ?? this.meterNumber,
      lastMeterReading: lastMeterReading ?? this.lastMeterReading,
      cachedBalance: cachedBalance ?? this.cachedBalance,
      serviceStatus: serviceStatus ?? this.serviceStatus,
      updatedAtUtc: updatedAtUtc ?? this.updatedAtUtc,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<int>(zoneId.value);
    }
    if (zoneName.present) {
      map['zone_name'] = Variable<String>(zoneName.value);
    }
    if (subscriptionPlanId.present) {
      map['subscription_plan_id'] = Variable<int>(subscriptionPlanId.value);
    }
    if (routeSequence.present) {
      map['route_sequence'] = Variable<int>(routeSequence.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (normalizedName.present) {
      map['normalized_name'] = Variable<String>(normalizedName.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (previousPhone.present) {
      map['previous_phone'] = Variable<String>(previousPhone.value);
    }
    if (phoneUpdatedAtUtc.present) {
      map['phone_updated_at_utc'] = Variable<DateTime>(phoneUpdatedAtUtc.value);
    }
    if (meterNumber.present) {
      map['meter_number'] = Variable<String>(meterNumber.value);
    }
    if (lastMeterReading.present) {
      map['last_meter_reading'] = Variable<double>(lastMeterReading.value);
    }
    if (cachedBalance.present) {
      map['cached_balance'] = Variable<int>(cachedBalance.value);
    }
    if (serviceStatus.present) {
      map['service_status'] = Variable<int>(serviceStatus.value);
    }
    if (updatedAtUtc.present) {
      map['updated_at_utc'] = Variable<DateTime>(updatedAtUtc.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSubscribersCompanion(')
          ..write('id: $id, ')
          ..write('zoneId: $zoneId, ')
          ..write('zoneName: $zoneName, ')
          ..write('subscriptionPlanId: $subscriptionPlanId, ')
          ..write('routeSequence: $routeSequence, ')
          ..write('fullName: $fullName, ')
          ..write('normalizedName: $normalizedName, ')
          ..write('phone: $phone, ')
          ..write('previousPhone: $previousPhone, ')
          ..write('phoneUpdatedAtUtc: $phoneUpdatedAtUtc, ')
          ..write('meterNumber: $meterNumber, ')
          ..write('lastMeterReading: $lastMeterReading, ')
          ..write('cachedBalance: $cachedBalance, ')
          ..write('serviceStatus: $serviceStatus, ')
          ..write('updatedAtUtc: $updatedAtUtc')
          ..write(')'))
        .toString();
  }
}

class $LocalReadingsQueueTable extends LocalReadingsQueue
    with TableInfo<$LocalReadingsQueueTable, LocalReadingsQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalReadingsQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subscriberIdMeta = const VerificationMeta(
    'subscriberId',
  );
  @override
  late final GeneratedColumn<int> subscriberId = GeneratedColumn<int>(
    'subscriber_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billingCycleIdMeta = const VerificationMeta(
    'billingCycleId',
  );
  @override
  late final GeneratedColumn<int> billingCycleId = GeneratedColumn<int>(
    'billing_cycle_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _previousReadingMeta = const VerificationMeta(
    'previousReading',
  );
  @override
  late final GeneratedColumn<double> previousReading = GeneratedColumn<double>(
    'previous_reading',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentReadingMeta = const VerificationMeta(
    'currentReading',
  );
  @override
  late final GeneratedColumn<double> currentReading = GeneratedColumn<double>(
    'current_reading',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _consumptionMeta = const VerificationMeta(
    'consumption',
  );
  @override
  late final GeneratedColumn<double> consumption = GeneratedColumn<double>(
    'consumption',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingStatusMeta = const VerificationMeta(
    'readingStatus',
  );
  @override
  late final GeneratedColumn<int> readingStatus = GeneratedColumn<int>(
    'reading_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _estimatedAmountMeta = const VerificationMeta(
    'estimatedAmount',
  );
  @override
  late final GeneratedColumn<int> estimatedAmount = GeneratedColumn<int>(
    'estimated_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readAtUtcMeta = const VerificationMeta(
    'readAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> readAtUtc = GeneratedColumn<DateTime>(
    'read_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<int> syncStatus = GeneratedColumn<int>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientUuid,
    subscriberId,
    billingCycleId,
    previousReading,
    currentReading,
    consumption,
    readingStatus,
    estimatedAmount,
    notes,
    readAtUtc,
    deviceId,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_readings_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalReadingsQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('subscriber_id')) {
      context.handle(
        _subscriberIdMeta,
        subscriberId.isAcceptableOrUnknown(
          data['subscriber_id']!,
          _subscriberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriberIdMeta);
    }
    if (data.containsKey('billing_cycle_id')) {
      context.handle(
        _billingCycleIdMeta,
        billingCycleId.isAcceptableOrUnknown(
          data['billing_cycle_id']!,
          _billingCycleIdMeta,
        ),
      );
    }
    if (data.containsKey('previous_reading')) {
      context.handle(
        _previousReadingMeta,
        previousReading.isAcceptableOrUnknown(
          data['previous_reading']!,
          _previousReadingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previousReadingMeta);
    }
    if (data.containsKey('current_reading')) {
      context.handle(
        _currentReadingMeta,
        currentReading.isAcceptableOrUnknown(
          data['current_reading']!,
          _currentReadingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentReadingMeta);
    }
    if (data.containsKey('consumption')) {
      context.handle(
        _consumptionMeta,
        consumption.isAcceptableOrUnknown(
          data['consumption']!,
          _consumptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_consumptionMeta);
    }
    if (data.containsKey('reading_status')) {
      context.handle(
        _readingStatusMeta,
        readingStatus.isAcceptableOrUnknown(
          data['reading_status']!,
          _readingStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_readingStatusMeta);
    }
    if (data.containsKey('estimated_amount')) {
      context.handle(
        _estimatedAmountMeta,
        estimatedAmount.isAcceptableOrUnknown(
          data['estimated_amount']!,
          _estimatedAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedAmountMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('read_at_utc')) {
      context.handle(
        _readAtUtcMeta,
        readAtUtc.isAcceptableOrUnknown(data['read_at_utc']!, _readAtUtcMeta),
      );
    } else if (isInserting) {
      context.missing(_readAtUtcMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientUuid};
  @override
  LocalReadingsQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalReadingsQueueData(
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      subscriberId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscriber_id'],
      )!,
      billingCycleId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}billing_cycle_id'],
      ),
      previousReading: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}previous_reading'],
      )!,
      currentReading: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}current_reading'],
      )!,
      consumption: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}consumption'],
      )!,
      readingStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reading_status'],
      )!,
      estimatedAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_amount'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      readAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at_utc'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $LocalReadingsQueueTable createAlias(String alias) {
    return $LocalReadingsQueueTable(attachedDatabase, alias);
  }
}

class LocalReadingsQueueData extends DataClass
    implements Insertable<LocalReadingsQueueData> {
  final String clientUuid;
  final int subscriberId;
  final int? billingCycleId;
  final double previousReading;
  final double currentReading;
  final double consumption;
  final int readingStatus;
  final int estimatedAmount;
  final String? notes;
  final DateTime readAtUtc;
  final String deviceId;
  final int syncStatus;
  const LocalReadingsQueueData({
    required this.clientUuid,
    required this.subscriberId,
    this.billingCycleId,
    required this.previousReading,
    required this.currentReading,
    required this.consumption,
    required this.readingStatus,
    required this.estimatedAmount,
    this.notes,
    required this.readAtUtc,
    required this.deviceId,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_uuid'] = Variable<String>(clientUuid);
    map['subscriber_id'] = Variable<int>(subscriberId);
    if (!nullToAbsent || billingCycleId != null) {
      map['billing_cycle_id'] = Variable<int>(billingCycleId);
    }
    map['previous_reading'] = Variable<double>(previousReading);
    map['current_reading'] = Variable<double>(currentReading);
    map['consumption'] = Variable<double>(consumption);
    map['reading_status'] = Variable<int>(readingStatus);
    map['estimated_amount'] = Variable<int>(estimatedAmount);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['read_at_utc'] = Variable<DateTime>(readAtUtc);
    map['device_id'] = Variable<String>(deviceId);
    map['sync_status'] = Variable<int>(syncStatus);
    return map;
  }

  LocalReadingsQueueCompanion toCompanion(bool nullToAbsent) {
    return LocalReadingsQueueCompanion(
      clientUuid: Value(clientUuid),
      subscriberId: Value(subscriberId),
      billingCycleId: billingCycleId == null && nullToAbsent
          ? const Value.absent()
          : Value(billingCycleId),
      previousReading: Value(previousReading),
      currentReading: Value(currentReading),
      consumption: Value(consumption),
      readingStatus: Value(readingStatus),
      estimatedAmount: Value(estimatedAmount),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      readAtUtc: Value(readAtUtc),
      deviceId: Value(deviceId),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalReadingsQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalReadingsQueueData(
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      subscriberId: serializer.fromJson<int>(json['subscriberId']),
      billingCycleId: serializer.fromJson<int?>(json['billingCycleId']),
      previousReading: serializer.fromJson<double>(json['previousReading']),
      currentReading: serializer.fromJson<double>(json['currentReading']),
      consumption: serializer.fromJson<double>(json['consumption']),
      readingStatus: serializer.fromJson<int>(json['readingStatus']),
      estimatedAmount: serializer.fromJson<int>(json['estimatedAmount']),
      notes: serializer.fromJson<String?>(json['notes']),
      readAtUtc: serializer.fromJson<DateTime>(json['readAtUtc']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      syncStatus: serializer.fromJson<int>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientUuid': serializer.toJson<String>(clientUuid),
      'subscriberId': serializer.toJson<int>(subscriberId),
      'billingCycleId': serializer.toJson<int?>(billingCycleId),
      'previousReading': serializer.toJson<double>(previousReading),
      'currentReading': serializer.toJson<double>(currentReading),
      'consumption': serializer.toJson<double>(consumption),
      'readingStatus': serializer.toJson<int>(readingStatus),
      'estimatedAmount': serializer.toJson<int>(estimatedAmount),
      'notes': serializer.toJson<String?>(notes),
      'readAtUtc': serializer.toJson<DateTime>(readAtUtc),
      'deviceId': serializer.toJson<String>(deviceId),
      'syncStatus': serializer.toJson<int>(syncStatus),
    };
  }

  LocalReadingsQueueData copyWith({
    String? clientUuid,
    int? subscriberId,
    Value<int?> billingCycleId = const Value.absent(),
    double? previousReading,
    double? currentReading,
    double? consumption,
    int? readingStatus,
    int? estimatedAmount,
    Value<String?> notes = const Value.absent(),
    DateTime? readAtUtc,
    String? deviceId,
    int? syncStatus,
  }) => LocalReadingsQueueData(
    clientUuid: clientUuid ?? this.clientUuid,
    subscriberId: subscriberId ?? this.subscriberId,
    billingCycleId: billingCycleId.present
        ? billingCycleId.value
        : this.billingCycleId,
    previousReading: previousReading ?? this.previousReading,
    currentReading: currentReading ?? this.currentReading,
    consumption: consumption ?? this.consumption,
    readingStatus: readingStatus ?? this.readingStatus,
    estimatedAmount: estimatedAmount ?? this.estimatedAmount,
    notes: notes.present ? notes.value : this.notes,
    readAtUtc: readAtUtc ?? this.readAtUtc,
    deviceId: deviceId ?? this.deviceId,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalReadingsQueueData copyWithCompanion(LocalReadingsQueueCompanion data) {
    return LocalReadingsQueueData(
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      subscriberId: data.subscriberId.present
          ? data.subscriberId.value
          : this.subscriberId,
      billingCycleId: data.billingCycleId.present
          ? data.billingCycleId.value
          : this.billingCycleId,
      previousReading: data.previousReading.present
          ? data.previousReading.value
          : this.previousReading,
      currentReading: data.currentReading.present
          ? data.currentReading.value
          : this.currentReading,
      consumption: data.consumption.present
          ? data.consumption.value
          : this.consumption,
      readingStatus: data.readingStatus.present
          ? data.readingStatus.value
          : this.readingStatus,
      estimatedAmount: data.estimatedAmount.present
          ? data.estimatedAmount.value
          : this.estimatedAmount,
      notes: data.notes.present ? data.notes.value : this.notes,
      readAtUtc: data.readAtUtc.present ? data.readAtUtc.value : this.readAtUtc,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalReadingsQueueData(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('billingCycleId: $billingCycleId, ')
          ..write('previousReading: $previousReading, ')
          ..write('currentReading: $currentReading, ')
          ..write('consumption: $consumption, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('estimatedAmount: $estimatedAmount, ')
          ..write('notes: $notes, ')
          ..write('readAtUtc: $readAtUtc, ')
          ..write('deviceId: $deviceId, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientUuid,
    subscriberId,
    billingCycleId,
    previousReading,
    currentReading,
    consumption,
    readingStatus,
    estimatedAmount,
    notes,
    readAtUtc,
    deviceId,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalReadingsQueueData &&
          other.clientUuid == this.clientUuid &&
          other.subscriberId == this.subscriberId &&
          other.billingCycleId == this.billingCycleId &&
          other.previousReading == this.previousReading &&
          other.currentReading == this.currentReading &&
          other.consumption == this.consumption &&
          other.readingStatus == this.readingStatus &&
          other.estimatedAmount == this.estimatedAmount &&
          other.notes == this.notes &&
          other.readAtUtc == this.readAtUtc &&
          other.deviceId == this.deviceId &&
          other.syncStatus == this.syncStatus);
}

class LocalReadingsQueueCompanion
    extends UpdateCompanion<LocalReadingsQueueData> {
  final Value<String> clientUuid;
  final Value<int> subscriberId;
  final Value<int?> billingCycleId;
  final Value<double> previousReading;
  final Value<double> currentReading;
  final Value<double> consumption;
  final Value<int> readingStatus;
  final Value<int> estimatedAmount;
  final Value<String?> notes;
  final Value<DateTime> readAtUtc;
  final Value<String> deviceId;
  final Value<int> syncStatus;
  final Value<int> rowid;
  const LocalReadingsQueueCompanion({
    this.clientUuid = const Value.absent(),
    this.subscriberId = const Value.absent(),
    this.billingCycleId = const Value.absent(),
    this.previousReading = const Value.absent(),
    this.currentReading = const Value.absent(),
    this.consumption = const Value.absent(),
    this.readingStatus = const Value.absent(),
    this.estimatedAmount = const Value.absent(),
    this.notes = const Value.absent(),
    this.readAtUtc = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalReadingsQueueCompanion.insert({
    required String clientUuid,
    required int subscriberId,
    this.billingCycleId = const Value.absent(),
    required double previousReading,
    required double currentReading,
    required double consumption,
    required int readingStatus,
    required int estimatedAmount,
    this.notes = const Value.absent(),
    required DateTime readAtUtc,
    required String deviceId,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       subscriberId = Value(subscriberId),
       previousReading = Value(previousReading),
       currentReading = Value(currentReading),
       consumption = Value(consumption),
       readingStatus = Value(readingStatus),
       estimatedAmount = Value(estimatedAmount),
       readAtUtc = Value(readAtUtc),
       deviceId = Value(deviceId);
  static Insertable<LocalReadingsQueueData> custom({
    Expression<String>? clientUuid,
    Expression<int>? subscriberId,
    Expression<int>? billingCycleId,
    Expression<double>? previousReading,
    Expression<double>? currentReading,
    Expression<double>? consumption,
    Expression<int>? readingStatus,
    Expression<int>? estimatedAmount,
    Expression<String>? notes,
    Expression<DateTime>? readAtUtc,
    Expression<String>? deviceId,
    Expression<int>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (subscriberId != null) 'subscriber_id': subscriberId,
      if (billingCycleId != null) 'billing_cycle_id': billingCycleId,
      if (previousReading != null) 'previous_reading': previousReading,
      if (currentReading != null) 'current_reading': currentReading,
      if (consumption != null) 'consumption': consumption,
      if (readingStatus != null) 'reading_status': readingStatus,
      if (estimatedAmount != null) 'estimated_amount': estimatedAmount,
      if (notes != null) 'notes': notes,
      if (readAtUtc != null) 'read_at_utc': readAtUtc,
      if (deviceId != null) 'device_id': deviceId,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalReadingsQueueCompanion copyWith({
    Value<String>? clientUuid,
    Value<int>? subscriberId,
    Value<int?>? billingCycleId,
    Value<double>? previousReading,
    Value<double>? currentReading,
    Value<double>? consumption,
    Value<int>? readingStatus,
    Value<int>? estimatedAmount,
    Value<String?>? notes,
    Value<DateTime>? readAtUtc,
    Value<String>? deviceId,
    Value<int>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalReadingsQueueCompanion(
      clientUuid: clientUuid ?? this.clientUuid,
      subscriberId: subscriberId ?? this.subscriberId,
      billingCycleId: billingCycleId ?? this.billingCycleId,
      previousReading: previousReading ?? this.previousReading,
      currentReading: currentReading ?? this.currentReading,
      consumption: consumption ?? this.consumption,
      readingStatus: readingStatus ?? this.readingStatus,
      estimatedAmount: estimatedAmount ?? this.estimatedAmount,
      notes: notes ?? this.notes,
      readAtUtc: readAtUtc ?? this.readAtUtc,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (subscriberId.present) {
      map['subscriber_id'] = Variable<int>(subscriberId.value);
    }
    if (billingCycleId.present) {
      map['billing_cycle_id'] = Variable<int>(billingCycleId.value);
    }
    if (previousReading.present) {
      map['previous_reading'] = Variable<double>(previousReading.value);
    }
    if (currentReading.present) {
      map['current_reading'] = Variable<double>(currentReading.value);
    }
    if (consumption.present) {
      map['consumption'] = Variable<double>(consumption.value);
    }
    if (readingStatus.present) {
      map['reading_status'] = Variable<int>(readingStatus.value);
    }
    if (estimatedAmount.present) {
      map['estimated_amount'] = Variable<int>(estimatedAmount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (readAtUtc.present) {
      map['read_at_utc'] = Variable<DateTime>(readAtUtc.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<int>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalReadingsQueueCompanion(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('billingCycleId: $billingCycleId, ')
          ..write('previousReading: $previousReading, ')
          ..write('currentReading: $currentReading, ')
          ..write('consumption: $consumption, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('estimatedAmount: $estimatedAmount, ')
          ..write('notes: $notes, ')
          ..write('readAtUtc: $readAtUtc, ')
          ..write('deviceId: $deviceId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPaymentsQueueTable extends LocalPaymentsQueue
    with TableInfo<$LocalPaymentsQueueTable, LocalPaymentsQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPaymentsQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientReceiptUuidMeta = const VerificationMeta(
    'clientReceiptUuid',
  );
  @override
  late final GeneratedColumn<String> clientReceiptUuid =
      GeneratedColumn<String>(
        'client_receipt_uuid',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _localReceiptCodeMeta = const VerificationMeta(
    'localReceiptCode',
  );
  @override
  late final GeneratedColumn<String> localReceiptCode = GeneratedColumn<String>(
    'local_receipt_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subscriberIdMeta = const VerificationMeta(
    'subscriberId',
  );
  @override
  late final GeneratedColumn<int> subscriberId = GeneratedColumn<int>(
    'subscriber_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _collectedByUserIdMeta = const VerificationMeta(
    'collectedByUserId',
  );
  @override
  late final GeneratedColumn<int> collectedByUserId = GeneratedColumn<int>(
    'collected_by_user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaidMeta = const VerificationMeta(
    'amountPaid',
  );
  @override
  late final GeneratedColumn<int> amountPaid = GeneratedColumn<int>(
    'amount_paid',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _printCountMeta = const VerificationMeta(
    'printCount',
  );
  @override
  late final GeneratedColumn<int> printCount = GeneratedColumn<int>(
    'print_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _collectedAtUtcMeta = const VerificationMeta(
    'collectedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> collectedAtUtc =
      GeneratedColumn<DateTime>(
        'collected_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<int> syncStatus = GeneratedColumn<int>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientReceiptUuid,
    localReceiptCode,
    subscriberId,
    collectedByUserId,
    deviceId,
    amountPaid,
    printCount,
    status,
    collectedAtUtc,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_payments_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPaymentsQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_receipt_uuid')) {
      context.handle(
        _clientReceiptUuidMeta,
        clientReceiptUuid.isAcceptableOrUnknown(
          data['client_receipt_uuid']!,
          _clientReceiptUuidMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientReceiptUuidMeta);
    }
    if (data.containsKey('local_receipt_code')) {
      context.handle(
        _localReceiptCodeMeta,
        localReceiptCode.isAcceptableOrUnknown(
          data['local_receipt_code']!,
          _localReceiptCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_localReceiptCodeMeta);
    }
    if (data.containsKey('subscriber_id')) {
      context.handle(
        _subscriberIdMeta,
        subscriberId.isAcceptableOrUnknown(
          data['subscriber_id']!,
          _subscriberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriberIdMeta);
    }
    if (data.containsKey('collected_by_user_id')) {
      context.handle(
        _collectedByUserIdMeta,
        collectedByUserId.isAcceptableOrUnknown(
          data['collected_by_user_id']!,
          _collectedByUserIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectedByUserIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('amount_paid')) {
      context.handle(
        _amountPaidMeta,
        amountPaid.isAcceptableOrUnknown(data['amount_paid']!, _amountPaidMeta),
      );
    } else if (isInserting) {
      context.missing(_amountPaidMeta);
    }
    if (data.containsKey('print_count')) {
      context.handle(
        _printCountMeta,
        printCount.isAcceptableOrUnknown(data['print_count']!, _printCountMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('collected_at_utc')) {
      context.handle(
        _collectedAtUtcMeta,
        collectedAtUtc.isAcceptableOrUnknown(
          data['collected_at_utc']!,
          _collectedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectedAtUtcMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientReceiptUuid};
  @override
  LocalPaymentsQueueData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPaymentsQueueData(
      clientReceiptUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_receipt_uuid'],
      )!,
      localReceiptCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_receipt_code'],
      )!,
      subscriberId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscriber_id'],
      )!,
      collectedByUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collected_by_user_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      amountPaid: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paid'],
      )!,
      printCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}print_count'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status'],
      )!,
      collectedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}collected_at_utc'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $LocalPaymentsQueueTable createAlias(String alias) {
    return $LocalPaymentsQueueTable(attachedDatabase, alias);
  }
}

class LocalPaymentsQueueData extends DataClass
    implements Insertable<LocalPaymentsQueueData> {
  final String clientReceiptUuid;
  final String localReceiptCode;
  final int subscriberId;
  final int collectedByUserId;
  final String deviceId;
  final int amountPaid;
  final int printCount;
  final int status;
  final DateTime collectedAtUtc;
  final int syncStatus;
  const LocalPaymentsQueueData({
    required this.clientReceiptUuid,
    required this.localReceiptCode,
    required this.subscriberId,
    required this.collectedByUserId,
    required this.deviceId,
    required this.amountPaid,
    required this.printCount,
    required this.status,
    required this.collectedAtUtc,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_receipt_uuid'] = Variable<String>(clientReceiptUuid);
    map['local_receipt_code'] = Variable<String>(localReceiptCode);
    map['subscriber_id'] = Variable<int>(subscriberId);
    map['collected_by_user_id'] = Variable<int>(collectedByUserId);
    map['device_id'] = Variable<String>(deviceId);
    map['amount_paid'] = Variable<int>(amountPaid);
    map['print_count'] = Variable<int>(printCount);
    map['status'] = Variable<int>(status);
    map['collected_at_utc'] = Variable<DateTime>(collectedAtUtc);
    map['sync_status'] = Variable<int>(syncStatus);
    return map;
  }

  LocalPaymentsQueueCompanion toCompanion(bool nullToAbsent) {
    return LocalPaymentsQueueCompanion(
      clientReceiptUuid: Value(clientReceiptUuid),
      localReceiptCode: Value(localReceiptCode),
      subscriberId: Value(subscriberId),
      collectedByUserId: Value(collectedByUserId),
      deviceId: Value(deviceId),
      amountPaid: Value(amountPaid),
      printCount: Value(printCount),
      status: Value(status),
      collectedAtUtc: Value(collectedAtUtc),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalPaymentsQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPaymentsQueueData(
      clientReceiptUuid: serializer.fromJson<String>(json['clientReceiptUuid']),
      localReceiptCode: serializer.fromJson<String>(json['localReceiptCode']),
      subscriberId: serializer.fromJson<int>(json['subscriberId']),
      collectedByUserId: serializer.fromJson<int>(json['collectedByUserId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      amountPaid: serializer.fromJson<int>(json['amountPaid']),
      printCount: serializer.fromJson<int>(json['printCount']),
      status: serializer.fromJson<int>(json['status']),
      collectedAtUtc: serializer.fromJson<DateTime>(json['collectedAtUtc']),
      syncStatus: serializer.fromJson<int>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientReceiptUuid': serializer.toJson<String>(clientReceiptUuid),
      'localReceiptCode': serializer.toJson<String>(localReceiptCode),
      'subscriberId': serializer.toJson<int>(subscriberId),
      'collectedByUserId': serializer.toJson<int>(collectedByUserId),
      'deviceId': serializer.toJson<String>(deviceId),
      'amountPaid': serializer.toJson<int>(amountPaid),
      'printCount': serializer.toJson<int>(printCount),
      'status': serializer.toJson<int>(status),
      'collectedAtUtc': serializer.toJson<DateTime>(collectedAtUtc),
      'syncStatus': serializer.toJson<int>(syncStatus),
    };
  }

  LocalPaymentsQueueData copyWith({
    String? clientReceiptUuid,
    String? localReceiptCode,
    int? subscriberId,
    int? collectedByUserId,
    String? deviceId,
    int? amountPaid,
    int? printCount,
    int? status,
    DateTime? collectedAtUtc,
    int? syncStatus,
  }) => LocalPaymentsQueueData(
    clientReceiptUuid: clientReceiptUuid ?? this.clientReceiptUuid,
    localReceiptCode: localReceiptCode ?? this.localReceiptCode,
    subscriberId: subscriberId ?? this.subscriberId,
    collectedByUserId: collectedByUserId ?? this.collectedByUserId,
    deviceId: deviceId ?? this.deviceId,
    amountPaid: amountPaid ?? this.amountPaid,
    printCount: printCount ?? this.printCount,
    status: status ?? this.status,
    collectedAtUtc: collectedAtUtc ?? this.collectedAtUtc,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalPaymentsQueueData copyWithCompanion(LocalPaymentsQueueCompanion data) {
    return LocalPaymentsQueueData(
      clientReceiptUuid: data.clientReceiptUuid.present
          ? data.clientReceiptUuid.value
          : this.clientReceiptUuid,
      localReceiptCode: data.localReceiptCode.present
          ? data.localReceiptCode.value
          : this.localReceiptCode,
      subscriberId: data.subscriberId.present
          ? data.subscriberId.value
          : this.subscriberId,
      collectedByUserId: data.collectedByUserId.present
          ? data.collectedByUserId.value
          : this.collectedByUserId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      amountPaid: data.amountPaid.present
          ? data.amountPaid.value
          : this.amountPaid,
      printCount: data.printCount.present
          ? data.printCount.value
          : this.printCount,
      status: data.status.present ? data.status.value : this.status,
      collectedAtUtc: data.collectedAtUtc.present
          ? data.collectedAtUtc.value
          : this.collectedAtUtc,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPaymentsQueueData(')
          ..write('clientReceiptUuid: $clientReceiptUuid, ')
          ..write('localReceiptCode: $localReceiptCode, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('collectedByUserId: $collectedByUserId, ')
          ..write('deviceId: $deviceId, ')
          ..write('amountPaid: $amountPaid, ')
          ..write('printCount: $printCount, ')
          ..write('status: $status, ')
          ..write('collectedAtUtc: $collectedAtUtc, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientReceiptUuid,
    localReceiptCode,
    subscriberId,
    collectedByUserId,
    deviceId,
    amountPaid,
    printCount,
    status,
    collectedAtUtc,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPaymentsQueueData &&
          other.clientReceiptUuid == this.clientReceiptUuid &&
          other.localReceiptCode == this.localReceiptCode &&
          other.subscriberId == this.subscriberId &&
          other.collectedByUserId == this.collectedByUserId &&
          other.deviceId == this.deviceId &&
          other.amountPaid == this.amountPaid &&
          other.printCount == this.printCount &&
          other.status == this.status &&
          other.collectedAtUtc == this.collectedAtUtc &&
          other.syncStatus == this.syncStatus);
}

class LocalPaymentsQueueCompanion
    extends UpdateCompanion<LocalPaymentsQueueData> {
  final Value<String> clientReceiptUuid;
  final Value<String> localReceiptCode;
  final Value<int> subscriberId;
  final Value<int> collectedByUserId;
  final Value<String> deviceId;
  final Value<int> amountPaid;
  final Value<int> printCount;
  final Value<int> status;
  final Value<DateTime> collectedAtUtc;
  final Value<int> syncStatus;
  final Value<int> rowid;
  const LocalPaymentsQueueCompanion({
    this.clientReceiptUuid = const Value.absent(),
    this.localReceiptCode = const Value.absent(),
    this.subscriberId = const Value.absent(),
    this.collectedByUserId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.amountPaid = const Value.absent(),
    this.printCount = const Value.absent(),
    this.status = const Value.absent(),
    this.collectedAtUtc = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPaymentsQueueCompanion.insert({
    required String clientReceiptUuid,
    required String localReceiptCode,
    required int subscriberId,
    required int collectedByUserId,
    required String deviceId,
    required int amountPaid,
    this.printCount = const Value.absent(),
    this.status = const Value.absent(),
    required DateTime collectedAtUtc,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientReceiptUuid = Value(clientReceiptUuid),
       localReceiptCode = Value(localReceiptCode),
       subscriberId = Value(subscriberId),
       collectedByUserId = Value(collectedByUserId),
       deviceId = Value(deviceId),
       amountPaid = Value(amountPaid),
       collectedAtUtc = Value(collectedAtUtc);
  static Insertable<LocalPaymentsQueueData> custom({
    Expression<String>? clientReceiptUuid,
    Expression<String>? localReceiptCode,
    Expression<int>? subscriberId,
    Expression<int>? collectedByUserId,
    Expression<String>? deviceId,
    Expression<int>? amountPaid,
    Expression<int>? printCount,
    Expression<int>? status,
    Expression<DateTime>? collectedAtUtc,
    Expression<int>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientReceiptUuid != null) 'client_receipt_uuid': clientReceiptUuid,
      if (localReceiptCode != null) 'local_receipt_code': localReceiptCode,
      if (subscriberId != null) 'subscriber_id': subscriberId,
      if (collectedByUserId != null) 'collected_by_user_id': collectedByUserId,
      if (deviceId != null) 'device_id': deviceId,
      if (amountPaid != null) 'amount_paid': amountPaid,
      if (printCount != null) 'print_count': printCount,
      if (status != null) 'status': status,
      if (collectedAtUtc != null) 'collected_at_utc': collectedAtUtc,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPaymentsQueueCompanion copyWith({
    Value<String>? clientReceiptUuid,
    Value<String>? localReceiptCode,
    Value<int>? subscriberId,
    Value<int>? collectedByUserId,
    Value<String>? deviceId,
    Value<int>? amountPaid,
    Value<int>? printCount,
    Value<int>? status,
    Value<DateTime>? collectedAtUtc,
    Value<int>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalPaymentsQueueCompanion(
      clientReceiptUuid: clientReceiptUuid ?? this.clientReceiptUuid,
      localReceiptCode: localReceiptCode ?? this.localReceiptCode,
      subscriberId: subscriberId ?? this.subscriberId,
      collectedByUserId: collectedByUserId ?? this.collectedByUserId,
      deviceId: deviceId ?? this.deviceId,
      amountPaid: amountPaid ?? this.amountPaid,
      printCount: printCount ?? this.printCount,
      status: status ?? this.status,
      collectedAtUtc: collectedAtUtc ?? this.collectedAtUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientReceiptUuid.present) {
      map['client_receipt_uuid'] = Variable<String>(clientReceiptUuid.value);
    }
    if (localReceiptCode.present) {
      map['local_receipt_code'] = Variable<String>(localReceiptCode.value);
    }
    if (subscriberId.present) {
      map['subscriber_id'] = Variable<int>(subscriberId.value);
    }
    if (collectedByUserId.present) {
      map['collected_by_user_id'] = Variable<int>(collectedByUserId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (amountPaid.present) {
      map['amount_paid'] = Variable<int>(amountPaid.value);
    }
    if (printCount.present) {
      map['print_count'] = Variable<int>(printCount.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (collectedAtUtc.present) {
      map['collected_at_utc'] = Variable<DateTime>(collectedAtUtc.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<int>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPaymentsQueueCompanion(')
          ..write('clientReceiptUuid: $clientReceiptUuid, ')
          ..write('localReceiptCode: $localReceiptCode, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('collectedByUserId: $collectedByUserId, ')
          ..write('deviceId: $deviceId, ')
          ..write('amountPaid: $amountPaid, ')
          ..write('printCount: $printCount, ')
          ..write('status: $status, ')
          ..write('collectedAtUtc: $collectedAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPhoneUpdatesQueueTable extends LocalPhoneUpdatesQueue
    with TableInfo<$LocalPhoneUpdatesQueueTable, LocalPhoneUpdatesQueueData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPhoneUpdatesQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subscriberIdMeta = const VerificationMeta(
    'subscriberId',
  );
  @override
  late final GeneratedColumn<int> subscriberId = GeneratedColumn<int>(
    'subscriber_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldPhoneMeta = const VerificationMeta(
    'oldPhone',
  );
  @override
  late final GeneratedColumn<String> oldPhone = GeneratedColumn<String>(
    'old_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _newPhoneMeta = const VerificationMeta(
    'newPhone',
  );
  @override
  late final GeneratedColumn<String> newPhone = GeneratedColumn<String>(
    'new_phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _changedAtUtcMeta = const VerificationMeta(
    'changedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> changedAtUtc = GeneratedColumn<DateTime>(
    'changed_at_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<int> syncStatus = GeneratedColumn<int>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientUuid,
    subscriberId,
    oldPhone,
    newPhone,
    reason,
    deviceId,
    changedAtUtc,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_phone_updates_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPhoneUpdatesQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('subscriber_id')) {
      context.handle(
        _subscriberIdMeta,
        subscriberId.isAcceptableOrUnknown(
          data['subscriber_id']!,
          _subscriberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriberIdMeta);
    }
    if (data.containsKey('old_phone')) {
      context.handle(
        _oldPhoneMeta,
        oldPhone.isAcceptableOrUnknown(data['old_phone']!, _oldPhoneMeta),
      );
    } else if (isInserting) {
      context.missing(_oldPhoneMeta);
    }
    if (data.containsKey('new_phone')) {
      context.handle(
        _newPhoneMeta,
        newPhone.isAcceptableOrUnknown(data['new_phone']!, _newPhoneMeta),
      );
    } else if (isInserting) {
      context.missing(_newPhoneMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('changed_at_utc')) {
      context.handle(
        _changedAtUtcMeta,
        changedAtUtc.isAcceptableOrUnknown(
          data['changed_at_utc']!,
          _changedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_changedAtUtcMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientUuid};
  @override
  LocalPhoneUpdatesQueueData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPhoneUpdatesQueueData(
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      subscriberId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscriber_id'],
      )!,
      oldPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}old_phone'],
      )!,
      newPhone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_phone'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      changedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}changed_at_utc'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $LocalPhoneUpdatesQueueTable createAlias(String alias) {
    return $LocalPhoneUpdatesQueueTable(attachedDatabase, alias);
  }
}

class LocalPhoneUpdatesQueueData extends DataClass
    implements Insertable<LocalPhoneUpdatesQueueData> {
  final String clientUuid;
  final int subscriberId;
  final String oldPhone;
  final String newPhone;
  final String reason;
  final String deviceId;
  final DateTime changedAtUtc;
  final int syncStatus;
  const LocalPhoneUpdatesQueueData({
    required this.clientUuid,
    required this.subscriberId,
    required this.oldPhone,
    required this.newPhone,
    required this.reason,
    required this.deviceId,
    required this.changedAtUtc,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_uuid'] = Variable<String>(clientUuid);
    map['subscriber_id'] = Variable<int>(subscriberId);
    map['old_phone'] = Variable<String>(oldPhone);
    map['new_phone'] = Variable<String>(newPhone);
    map['reason'] = Variable<String>(reason);
    map['device_id'] = Variable<String>(deviceId);
    map['changed_at_utc'] = Variable<DateTime>(changedAtUtc);
    map['sync_status'] = Variable<int>(syncStatus);
    return map;
  }

  LocalPhoneUpdatesQueueCompanion toCompanion(bool nullToAbsent) {
    return LocalPhoneUpdatesQueueCompanion(
      clientUuid: Value(clientUuid),
      subscriberId: Value(subscriberId),
      oldPhone: Value(oldPhone),
      newPhone: Value(newPhone),
      reason: Value(reason),
      deviceId: Value(deviceId),
      changedAtUtc: Value(changedAtUtc),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalPhoneUpdatesQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPhoneUpdatesQueueData(
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      subscriberId: serializer.fromJson<int>(json['subscriberId']),
      oldPhone: serializer.fromJson<String>(json['oldPhone']),
      newPhone: serializer.fromJson<String>(json['newPhone']),
      reason: serializer.fromJson<String>(json['reason']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      changedAtUtc: serializer.fromJson<DateTime>(json['changedAtUtc']),
      syncStatus: serializer.fromJson<int>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientUuid': serializer.toJson<String>(clientUuid),
      'subscriberId': serializer.toJson<int>(subscriberId),
      'oldPhone': serializer.toJson<String>(oldPhone),
      'newPhone': serializer.toJson<String>(newPhone),
      'reason': serializer.toJson<String>(reason),
      'deviceId': serializer.toJson<String>(deviceId),
      'changedAtUtc': serializer.toJson<DateTime>(changedAtUtc),
      'syncStatus': serializer.toJson<int>(syncStatus),
    };
  }

  LocalPhoneUpdatesQueueData copyWith({
    String? clientUuid,
    int? subscriberId,
    String? oldPhone,
    String? newPhone,
    String? reason,
    String? deviceId,
    DateTime? changedAtUtc,
    int? syncStatus,
  }) => LocalPhoneUpdatesQueueData(
    clientUuid: clientUuid ?? this.clientUuid,
    subscriberId: subscriberId ?? this.subscriberId,
    oldPhone: oldPhone ?? this.oldPhone,
    newPhone: newPhone ?? this.newPhone,
    reason: reason ?? this.reason,
    deviceId: deviceId ?? this.deviceId,
    changedAtUtc: changedAtUtc ?? this.changedAtUtc,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalPhoneUpdatesQueueData copyWithCompanion(
    LocalPhoneUpdatesQueueCompanion data,
  ) {
    return LocalPhoneUpdatesQueueData(
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      subscriberId: data.subscriberId.present
          ? data.subscriberId.value
          : this.subscriberId,
      oldPhone: data.oldPhone.present ? data.oldPhone.value : this.oldPhone,
      newPhone: data.newPhone.present ? data.newPhone.value : this.newPhone,
      reason: data.reason.present ? data.reason.value : this.reason,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      changedAtUtc: data.changedAtUtc.present
          ? data.changedAtUtc.value
          : this.changedAtUtc,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPhoneUpdatesQueueData(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('oldPhone: $oldPhone, ')
          ..write('newPhone: $newPhone, ')
          ..write('reason: $reason, ')
          ..write('deviceId: $deviceId, ')
          ..write('changedAtUtc: $changedAtUtc, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientUuid,
    subscriberId,
    oldPhone,
    newPhone,
    reason,
    deviceId,
    changedAtUtc,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPhoneUpdatesQueueData &&
          other.clientUuid == this.clientUuid &&
          other.subscriberId == this.subscriberId &&
          other.oldPhone == this.oldPhone &&
          other.newPhone == this.newPhone &&
          other.reason == this.reason &&
          other.deviceId == this.deviceId &&
          other.changedAtUtc == this.changedAtUtc &&
          other.syncStatus == this.syncStatus);
}

class LocalPhoneUpdatesQueueCompanion
    extends UpdateCompanion<LocalPhoneUpdatesQueueData> {
  final Value<String> clientUuid;
  final Value<int> subscriberId;
  final Value<String> oldPhone;
  final Value<String> newPhone;
  final Value<String> reason;
  final Value<String> deviceId;
  final Value<DateTime> changedAtUtc;
  final Value<int> syncStatus;
  final Value<int> rowid;
  const LocalPhoneUpdatesQueueCompanion({
    this.clientUuid = const Value.absent(),
    this.subscriberId = const Value.absent(),
    this.oldPhone = const Value.absent(),
    this.newPhone = const Value.absent(),
    this.reason = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.changedAtUtc = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPhoneUpdatesQueueCompanion.insert({
    required String clientUuid,
    required int subscriberId,
    required String oldPhone,
    required String newPhone,
    required String reason,
    required String deviceId,
    required DateTime changedAtUtc,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       subscriberId = Value(subscriberId),
       oldPhone = Value(oldPhone),
       newPhone = Value(newPhone),
       reason = Value(reason),
       deviceId = Value(deviceId),
       changedAtUtc = Value(changedAtUtc);
  static Insertable<LocalPhoneUpdatesQueueData> custom({
    Expression<String>? clientUuid,
    Expression<int>? subscriberId,
    Expression<String>? oldPhone,
    Expression<String>? newPhone,
    Expression<String>? reason,
    Expression<String>? deviceId,
    Expression<DateTime>? changedAtUtc,
    Expression<int>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (subscriberId != null) 'subscriber_id': subscriberId,
      if (oldPhone != null) 'old_phone': oldPhone,
      if (newPhone != null) 'new_phone': newPhone,
      if (reason != null) 'reason': reason,
      if (deviceId != null) 'device_id': deviceId,
      if (changedAtUtc != null) 'changed_at_utc': changedAtUtc,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPhoneUpdatesQueueCompanion copyWith({
    Value<String>? clientUuid,
    Value<int>? subscriberId,
    Value<String>? oldPhone,
    Value<String>? newPhone,
    Value<String>? reason,
    Value<String>? deviceId,
    Value<DateTime>? changedAtUtc,
    Value<int>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalPhoneUpdatesQueueCompanion(
      clientUuid: clientUuid ?? this.clientUuid,
      subscriberId: subscriberId ?? this.subscriberId,
      oldPhone: oldPhone ?? this.oldPhone,
      newPhone: newPhone ?? this.newPhone,
      reason: reason ?? this.reason,
      deviceId: deviceId ?? this.deviceId,
      changedAtUtc: changedAtUtc ?? this.changedAtUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (subscriberId.present) {
      map['subscriber_id'] = Variable<int>(subscriberId.value);
    }
    if (oldPhone.present) {
      map['old_phone'] = Variable<String>(oldPhone.value);
    }
    if (newPhone.present) {
      map['new_phone'] = Variable<String>(newPhone.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (changedAtUtc.present) {
      map['changed_at_utc'] = Variable<DateTime>(changedAtUtc.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<int>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPhoneUpdatesQueueCompanion(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('oldPhone: $oldPhone, ')
          ..write('newPhone: $newPhone, ')
          ..write('reason: $reason, ')
          ..write('deviceId: $deviceId, ')
          ..write('changedAtUtc: $changedAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMeterReplacementsQueueTable extends LocalMeterReplacementsQueue
    with
        TableInfo<
          $LocalMeterReplacementsQueueTable,
          LocalMeterReplacementsQueueData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMeterReplacementsQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subscriberIdMeta = const VerificationMeta(
    'subscriberId',
  );
  @override
  late final GeneratedColumn<int> subscriberId = GeneratedColumn<int>(
    'subscriber_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldMeterNumberMeta = const VerificationMeta(
    'oldMeterNumber',
  );
  @override
  late final GeneratedColumn<String> oldMeterNumber = GeneratedColumn<String>(
    'old_meter_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _newMeterNumberMeta = const VerificationMeta(
    'newMeterNumber',
  );
  @override
  late final GeneratedColumn<String> newMeterNumber = GeneratedColumn<String>(
    'new_meter_number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replacementTypeMeta = const VerificationMeta(
    'replacementType',
  );
  @override
  late final GeneratedColumn<int> replacementType = GeneratedColumn<int>(
    'replacement_type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldMeterFinalReadingMeta =
      const VerificationMeta('oldMeterFinalReading');
  @override
  late final GeneratedColumn<double> oldMeterFinalReading =
      GeneratedColumn<double>(
        'old_meter_final_reading',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _newMeterInitialReadingMeta =
      const VerificationMeta('newMeterInitialReading');
  @override
  late final GeneratedColumn<double> newMeterInitialReading =
      GeneratedColumn<double>(
        'new_meter_initial_reading',
        aliasedName,
        false,
        type: DriftSqlType.double,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _replacedAtUtcMeta = const VerificationMeta(
    'replacedAtUtc',
  );
  @override
  late final GeneratedColumn<DateTime> replacedAtUtc =
      GeneratedColumn<DateTime>(
        'replaced_at_utc',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<int> syncStatus = GeneratedColumn<int>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    clientUuid,
    subscriberId,
    oldMeterNumber,
    newMeterNumber,
    replacementType,
    oldMeterFinalReading,
    newMeterInitialReading,
    reason,
    deviceId,
    replacedAtUtc,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_meter_replacements_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMeterReplacementsQueueData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('subscriber_id')) {
      context.handle(
        _subscriberIdMeta,
        subscriberId.isAcceptableOrUnknown(
          data['subscriber_id']!,
          _subscriberIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscriberIdMeta);
    }
    if (data.containsKey('old_meter_number')) {
      context.handle(
        _oldMeterNumberMeta,
        oldMeterNumber.isAcceptableOrUnknown(
          data['old_meter_number']!,
          _oldMeterNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_oldMeterNumberMeta);
    }
    if (data.containsKey('new_meter_number')) {
      context.handle(
        _newMeterNumberMeta,
        newMeterNumber.isAcceptableOrUnknown(
          data['new_meter_number']!,
          _newMeterNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_newMeterNumberMeta);
    }
    if (data.containsKey('replacement_type')) {
      context.handle(
        _replacementTypeMeta,
        replacementType.isAcceptableOrUnknown(
          data['replacement_type']!,
          _replacementTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_replacementTypeMeta);
    }
    if (data.containsKey('old_meter_final_reading')) {
      context.handle(
        _oldMeterFinalReadingMeta,
        oldMeterFinalReading.isAcceptableOrUnknown(
          data['old_meter_final_reading']!,
          _oldMeterFinalReadingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_oldMeterFinalReadingMeta);
    }
    if (data.containsKey('new_meter_initial_reading')) {
      context.handle(
        _newMeterInitialReadingMeta,
        newMeterInitialReading.isAcceptableOrUnknown(
          data['new_meter_initial_reading']!,
          _newMeterInitialReadingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_newMeterInitialReadingMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('replaced_at_utc')) {
      context.handle(
        _replacedAtUtcMeta,
        replacedAtUtc.isAcceptableOrUnknown(
          data['replaced_at_utc']!,
          _replacedAtUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_replacedAtUtcMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {clientUuid};
  @override
  LocalMeterReplacementsQueueData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMeterReplacementsQueueData(
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      subscriberId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subscriber_id'],
      )!,
      oldMeterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}old_meter_number'],
      )!,
      newMeterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_meter_number'],
      )!,
      replacementType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}replacement_type'],
      )!,
      oldMeterFinalReading: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}old_meter_final_reading'],
      )!,
      newMeterInitialReading: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}new_meter_initial_reading'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      replacedAtUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}replaced_at_utc'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  $LocalMeterReplacementsQueueTable createAlias(String alias) {
    return $LocalMeterReplacementsQueueTable(attachedDatabase, alias);
  }
}

class LocalMeterReplacementsQueueData extends DataClass
    implements Insertable<LocalMeterReplacementsQueueData> {
  final String clientUuid;
  final int subscriberId;
  final String oldMeterNumber;
  final String newMeterNumber;
  final int replacementType;
  final double oldMeterFinalReading;
  final double newMeterInitialReading;
  final String reason;
  final String deviceId;
  final DateTime replacedAtUtc;
  final int syncStatus;
  const LocalMeterReplacementsQueueData({
    required this.clientUuid,
    required this.subscriberId,
    required this.oldMeterNumber,
    required this.newMeterNumber,
    required this.replacementType,
    required this.oldMeterFinalReading,
    required this.newMeterInitialReading,
    required this.reason,
    required this.deviceId,
    required this.replacedAtUtc,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['client_uuid'] = Variable<String>(clientUuid);
    map['subscriber_id'] = Variable<int>(subscriberId);
    map['old_meter_number'] = Variable<String>(oldMeterNumber);
    map['new_meter_number'] = Variable<String>(newMeterNumber);
    map['replacement_type'] = Variable<int>(replacementType);
    map['old_meter_final_reading'] = Variable<double>(oldMeterFinalReading);
    map['new_meter_initial_reading'] = Variable<double>(newMeterInitialReading);
    map['reason'] = Variable<String>(reason);
    map['device_id'] = Variable<String>(deviceId);
    map['replaced_at_utc'] = Variable<DateTime>(replacedAtUtc);
    map['sync_status'] = Variable<int>(syncStatus);
    return map;
  }

  LocalMeterReplacementsQueueCompanion toCompanion(bool nullToAbsent) {
    return LocalMeterReplacementsQueueCompanion(
      clientUuid: Value(clientUuid),
      subscriberId: Value(subscriberId),
      oldMeterNumber: Value(oldMeterNumber),
      newMeterNumber: Value(newMeterNumber),
      replacementType: Value(replacementType),
      oldMeterFinalReading: Value(oldMeterFinalReading),
      newMeterInitialReading: Value(newMeterInitialReading),
      reason: Value(reason),
      deviceId: Value(deviceId),
      replacedAtUtc: Value(replacedAtUtc),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalMeterReplacementsQueueData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMeterReplacementsQueueData(
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      subscriberId: serializer.fromJson<int>(json['subscriberId']),
      oldMeterNumber: serializer.fromJson<String>(json['oldMeterNumber']),
      newMeterNumber: serializer.fromJson<String>(json['newMeterNumber']),
      replacementType: serializer.fromJson<int>(json['replacementType']),
      oldMeterFinalReading: serializer.fromJson<double>(
        json['oldMeterFinalReading'],
      ),
      newMeterInitialReading: serializer.fromJson<double>(
        json['newMeterInitialReading'],
      ),
      reason: serializer.fromJson<String>(json['reason']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      replacedAtUtc: serializer.fromJson<DateTime>(json['replacedAtUtc']),
      syncStatus: serializer.fromJson<int>(json['syncStatus']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'clientUuid': serializer.toJson<String>(clientUuid),
      'subscriberId': serializer.toJson<int>(subscriberId),
      'oldMeterNumber': serializer.toJson<String>(oldMeterNumber),
      'newMeterNumber': serializer.toJson<String>(newMeterNumber),
      'replacementType': serializer.toJson<int>(replacementType),
      'oldMeterFinalReading': serializer.toJson<double>(oldMeterFinalReading),
      'newMeterInitialReading': serializer.toJson<double>(
        newMeterInitialReading,
      ),
      'reason': serializer.toJson<String>(reason),
      'deviceId': serializer.toJson<String>(deviceId),
      'replacedAtUtc': serializer.toJson<DateTime>(replacedAtUtc),
      'syncStatus': serializer.toJson<int>(syncStatus),
    };
  }

  LocalMeterReplacementsQueueData copyWith({
    String? clientUuid,
    int? subscriberId,
    String? oldMeterNumber,
    String? newMeterNumber,
    int? replacementType,
    double? oldMeterFinalReading,
    double? newMeterInitialReading,
    String? reason,
    String? deviceId,
    DateTime? replacedAtUtc,
    int? syncStatus,
  }) => LocalMeterReplacementsQueueData(
    clientUuid: clientUuid ?? this.clientUuid,
    subscriberId: subscriberId ?? this.subscriberId,
    oldMeterNumber: oldMeterNumber ?? this.oldMeterNumber,
    newMeterNumber: newMeterNumber ?? this.newMeterNumber,
    replacementType: replacementType ?? this.replacementType,
    oldMeterFinalReading: oldMeterFinalReading ?? this.oldMeterFinalReading,
    newMeterInitialReading:
        newMeterInitialReading ?? this.newMeterInitialReading,
    reason: reason ?? this.reason,
    deviceId: deviceId ?? this.deviceId,
    replacedAtUtc: replacedAtUtc ?? this.replacedAtUtc,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalMeterReplacementsQueueData copyWithCompanion(
    LocalMeterReplacementsQueueCompanion data,
  ) {
    return LocalMeterReplacementsQueueData(
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      subscriberId: data.subscriberId.present
          ? data.subscriberId.value
          : this.subscriberId,
      oldMeterNumber: data.oldMeterNumber.present
          ? data.oldMeterNumber.value
          : this.oldMeterNumber,
      newMeterNumber: data.newMeterNumber.present
          ? data.newMeterNumber.value
          : this.newMeterNumber,
      replacementType: data.replacementType.present
          ? data.replacementType.value
          : this.replacementType,
      oldMeterFinalReading: data.oldMeterFinalReading.present
          ? data.oldMeterFinalReading.value
          : this.oldMeterFinalReading,
      newMeterInitialReading: data.newMeterInitialReading.present
          ? data.newMeterInitialReading.value
          : this.newMeterInitialReading,
      reason: data.reason.present ? data.reason.value : this.reason,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      replacedAtUtc: data.replacedAtUtc.present
          ? data.replacedAtUtc.value
          : this.replacedAtUtc,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMeterReplacementsQueueData(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('oldMeterNumber: $oldMeterNumber, ')
          ..write('newMeterNumber: $newMeterNumber, ')
          ..write('replacementType: $replacementType, ')
          ..write('oldMeterFinalReading: $oldMeterFinalReading, ')
          ..write('newMeterInitialReading: $newMeterInitialReading, ')
          ..write('reason: $reason, ')
          ..write('deviceId: $deviceId, ')
          ..write('replacedAtUtc: $replacedAtUtc, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    clientUuid,
    subscriberId,
    oldMeterNumber,
    newMeterNumber,
    replacementType,
    oldMeterFinalReading,
    newMeterInitialReading,
    reason,
    deviceId,
    replacedAtUtc,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMeterReplacementsQueueData &&
          other.clientUuid == this.clientUuid &&
          other.subscriberId == this.subscriberId &&
          other.oldMeterNumber == this.oldMeterNumber &&
          other.newMeterNumber == this.newMeterNumber &&
          other.replacementType == this.replacementType &&
          other.oldMeterFinalReading == this.oldMeterFinalReading &&
          other.newMeterInitialReading == this.newMeterInitialReading &&
          other.reason == this.reason &&
          other.deviceId == this.deviceId &&
          other.replacedAtUtc == this.replacedAtUtc &&
          other.syncStatus == this.syncStatus);
}

class LocalMeterReplacementsQueueCompanion
    extends UpdateCompanion<LocalMeterReplacementsQueueData> {
  final Value<String> clientUuid;
  final Value<int> subscriberId;
  final Value<String> oldMeterNumber;
  final Value<String> newMeterNumber;
  final Value<int> replacementType;
  final Value<double> oldMeterFinalReading;
  final Value<double> newMeterInitialReading;
  final Value<String> reason;
  final Value<String> deviceId;
  final Value<DateTime> replacedAtUtc;
  final Value<int> syncStatus;
  final Value<int> rowid;
  const LocalMeterReplacementsQueueCompanion({
    this.clientUuid = const Value.absent(),
    this.subscriberId = const Value.absent(),
    this.oldMeterNumber = const Value.absent(),
    this.newMeterNumber = const Value.absent(),
    this.replacementType = const Value.absent(),
    this.oldMeterFinalReading = const Value.absent(),
    this.newMeterInitialReading = const Value.absent(),
    this.reason = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.replacedAtUtc = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMeterReplacementsQueueCompanion.insert({
    required String clientUuid,
    required int subscriberId,
    required String oldMeterNumber,
    required String newMeterNumber,
    required int replacementType,
    required double oldMeterFinalReading,
    required double newMeterInitialReading,
    required String reason,
    required String deviceId,
    required DateTime replacedAtUtc,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       subscriberId = Value(subscriberId),
       oldMeterNumber = Value(oldMeterNumber),
       newMeterNumber = Value(newMeterNumber),
       replacementType = Value(replacementType),
       oldMeterFinalReading = Value(oldMeterFinalReading),
       newMeterInitialReading = Value(newMeterInitialReading),
       reason = Value(reason),
       deviceId = Value(deviceId),
       replacedAtUtc = Value(replacedAtUtc);
  static Insertable<LocalMeterReplacementsQueueData> custom({
    Expression<String>? clientUuid,
    Expression<int>? subscriberId,
    Expression<String>? oldMeterNumber,
    Expression<String>? newMeterNumber,
    Expression<int>? replacementType,
    Expression<double>? oldMeterFinalReading,
    Expression<double>? newMeterInitialReading,
    Expression<String>? reason,
    Expression<String>? deviceId,
    Expression<DateTime>? replacedAtUtc,
    Expression<int>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (subscriberId != null) 'subscriber_id': subscriberId,
      if (oldMeterNumber != null) 'old_meter_number': oldMeterNumber,
      if (newMeterNumber != null) 'new_meter_number': newMeterNumber,
      if (replacementType != null) 'replacement_type': replacementType,
      if (oldMeterFinalReading != null)
        'old_meter_final_reading': oldMeterFinalReading,
      if (newMeterInitialReading != null)
        'new_meter_initial_reading': newMeterInitialReading,
      if (reason != null) 'reason': reason,
      if (deviceId != null) 'device_id': deviceId,
      if (replacedAtUtc != null) 'replaced_at_utc': replacedAtUtc,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMeterReplacementsQueueCompanion copyWith({
    Value<String>? clientUuid,
    Value<int>? subscriberId,
    Value<String>? oldMeterNumber,
    Value<String>? newMeterNumber,
    Value<int>? replacementType,
    Value<double>? oldMeterFinalReading,
    Value<double>? newMeterInitialReading,
    Value<String>? reason,
    Value<String>? deviceId,
    Value<DateTime>? replacedAtUtc,
    Value<int>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalMeterReplacementsQueueCompanion(
      clientUuid: clientUuid ?? this.clientUuid,
      subscriberId: subscriberId ?? this.subscriberId,
      oldMeterNumber: oldMeterNumber ?? this.oldMeterNumber,
      newMeterNumber: newMeterNumber ?? this.newMeterNumber,
      replacementType: replacementType ?? this.replacementType,
      oldMeterFinalReading: oldMeterFinalReading ?? this.oldMeterFinalReading,
      newMeterInitialReading:
          newMeterInitialReading ?? this.newMeterInitialReading,
      reason: reason ?? this.reason,
      deviceId: deviceId ?? this.deviceId,
      replacedAtUtc: replacedAtUtc ?? this.replacedAtUtc,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (subscriberId.present) {
      map['subscriber_id'] = Variable<int>(subscriberId.value);
    }
    if (oldMeterNumber.present) {
      map['old_meter_number'] = Variable<String>(oldMeterNumber.value);
    }
    if (newMeterNumber.present) {
      map['new_meter_number'] = Variable<String>(newMeterNumber.value);
    }
    if (replacementType.present) {
      map['replacement_type'] = Variable<int>(replacementType.value);
    }
    if (oldMeterFinalReading.present) {
      map['old_meter_final_reading'] = Variable<double>(
        oldMeterFinalReading.value,
      );
    }
    if (newMeterInitialReading.present) {
      map['new_meter_initial_reading'] = Variable<double>(
        newMeterInitialReading.value,
      );
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (replacedAtUtc.present) {
      map['replaced_at_utc'] = Variable<DateTime>(replacedAtUtc.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<int>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMeterReplacementsQueueCompanion(')
          ..write('clientUuid: $clientUuid, ')
          ..write('subscriberId: $subscriberId, ')
          ..write('oldMeterNumber: $oldMeterNumber, ')
          ..write('newMeterNumber: $newMeterNumber, ')
          ..write('replacementType: $replacementType, ')
          ..write('oldMeterFinalReading: $oldMeterFinalReading, ')
          ..write('newMeterInitialReading: $newMeterInitialReading, ')
          ..write('reason: $reason, ')
          ..write('deviceId: $deviceId, ')
          ..write('replacedAtUtc: $replacedAtUtc, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalSessionConfigsTable localSessionConfigs =
      $LocalSessionConfigsTable(this);
  late final $LocalSubscriptionPlansTable localSubscriptionPlans =
      $LocalSubscriptionPlansTable(this);
  late final $LocalSubscribersTable localSubscribers = $LocalSubscribersTable(
    this,
  );
  late final $LocalReadingsQueueTable localReadingsQueue =
      $LocalReadingsQueueTable(this);
  late final $LocalPaymentsQueueTable localPaymentsQueue =
      $LocalPaymentsQueueTable(this);
  late final $LocalPhoneUpdatesQueueTable localPhoneUpdatesQueue =
      $LocalPhoneUpdatesQueueTable(this);
  late final $LocalMeterReplacementsQueueTable localMeterReplacementsQueue =
      $LocalMeterReplacementsQueueTable(this);
  late final Index idxSubscribersPhone = Index(
    'idx_subscribers_phone',
    'CREATE INDEX idx_subscribers_phone ON local_subscribers (phone)',
  );
  late final Index idxSubscribersPreviousPhone = Index(
    'idx_subscribers_previous_phone',
    'CREATE INDEX idx_subscribers_previous_phone ON local_subscribers (previous_phone)',
  );
  late final Index idxSubscribersMeter = Index(
    'idx_subscribers_meter',
    'CREATE INDEX idx_subscribers_meter ON local_subscribers (meter_number)',
  );
  late final Index idxSubscribersName = Index(
    'idx_subscribers_name',
    'CREATE INDEX idx_subscribers_name ON local_subscribers (normalized_name)',
  );
  late final Index idxSubscribersRoute = Index(
    'idx_subscribers_route',
    'CREATE INDEX idx_subscribers_route ON local_subscribers (zone_id, route_sequence)',
  );
  late final SessionDao sessionDao = SessionDao(this as AppDatabase);
  late final SubscriberDao subscriberDao = SubscriberDao(this as AppDatabase);
  late final ReadingQueueDao readingQueueDao = ReadingQueueDao(
    this as AppDatabase,
  );
  late final PaymentQueueDao paymentQueueDao = PaymentQueueDao(
    this as AppDatabase,
  );
  late final FieldHardeningDao fieldHardeningDao = FieldHardeningDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localSessionConfigs,
    localSubscriptionPlans,
    localSubscribers,
    localReadingsQueue,
    localPaymentsQueue,
    localPhoneUpdatesQueue,
    localMeterReplacementsQueue,
    idxSubscribersPhone,
    idxSubscribersPreviousPhone,
    idxSubscribersMeter,
    idxSubscribersName,
    idxSubscribersRoute,
  ];
}

typedef $$LocalSessionConfigsTableCreateCompanionBuilder =
    LocalSessionConfigsCompanion Function({
      Value<int> id,
      required int stationId,
      required String stationName,
      required String stationPhone,
      Value<int?> activeBillingCycleId,
      Value<String?> activeCycleName,
      Value<int> activeLockedKwhPrice,
      required int userId,
      required String userFullName,
      required int userRole,
      Value<bool> isUserActive,
      required String deviceId,
      Value<int> receiptCounter,
      Value<DateTime?> lastPulledAtUtc,
      Value<DateTime?> lastSyncedServerTimeUtc,
      Value<int?> lastSyncedMonotonicMs,
      Value<int> disconnectionThreshold,
      Value<int> maxOverdueWeeks,
      Value<int?> maxOfflineCashLimit,
      Value<int?> maxOfflineHoursLimit,
      Value<bool> hasPendingChanges,
    });
typedef $$LocalSessionConfigsTableUpdateCompanionBuilder =
    LocalSessionConfigsCompanion Function({
      Value<int> id,
      Value<int> stationId,
      Value<String> stationName,
      Value<String> stationPhone,
      Value<int?> activeBillingCycleId,
      Value<String?> activeCycleName,
      Value<int> activeLockedKwhPrice,
      Value<int> userId,
      Value<String> userFullName,
      Value<int> userRole,
      Value<bool> isUserActive,
      Value<String> deviceId,
      Value<int> receiptCounter,
      Value<DateTime?> lastPulledAtUtc,
      Value<DateTime?> lastSyncedServerTimeUtc,
      Value<int?> lastSyncedMonotonicMs,
      Value<int> disconnectionThreshold,
      Value<int> maxOverdueWeeks,
      Value<int?> maxOfflineCashLimit,
      Value<int?> maxOfflineHoursLimit,
      Value<bool> hasPendingChanges,
    });

class $$LocalSessionConfigsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSessionConfigsTable> {
  $$LocalSessionConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stationId => $composableBuilder(
    column: $table.stationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stationName => $composableBuilder(
    column: $table.stationName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stationPhone => $composableBuilder(
    column: $table.stationPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activeBillingCycleId => $composableBuilder(
    column: $table.activeBillingCycleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeCycleName => $composableBuilder(
    column: $table.activeCycleName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activeLockedKwhPrice => $composableBuilder(
    column: $table.activeLockedKwhPrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userFullName => $composableBuilder(
    column: $table.userFullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userRole => $composableBuilder(
    column: $table.userRole,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isUserActive => $composableBuilder(
    column: $table.isUserActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receiptCounter => $composableBuilder(
    column: $table.receiptCounter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastPulledAtUtc => $composableBuilder(
    column: $table.lastPulledAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedServerTimeUtc => $composableBuilder(
    column: $table.lastSyncedServerTimeUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncedMonotonicMs => $composableBuilder(
    column: $table.lastSyncedMonotonicMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get disconnectionThreshold => $composableBuilder(
    column: $table.disconnectionThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxOverdueWeeks => $composableBuilder(
    column: $table.maxOverdueWeeks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxOfflineCashLimit => $composableBuilder(
    column: $table.maxOfflineCashLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxOfflineHoursLimit => $composableBuilder(
    column: $table.maxOfflineHoursLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasPendingChanges => $composableBuilder(
    column: $table.hasPendingChanges,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalSessionConfigsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSessionConfigsTable> {
  $$LocalSessionConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stationId => $composableBuilder(
    column: $table.stationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stationName => $composableBuilder(
    column: $table.stationName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stationPhone => $composableBuilder(
    column: $table.stationPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeBillingCycleId => $composableBuilder(
    column: $table.activeBillingCycleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeCycleName => $composableBuilder(
    column: $table.activeCycleName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeLockedKwhPrice => $composableBuilder(
    column: $table.activeLockedKwhPrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userFullName => $composableBuilder(
    column: $table.userFullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userRole => $composableBuilder(
    column: $table.userRole,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isUserActive => $composableBuilder(
    column: $table.isUserActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receiptCounter => $composableBuilder(
    column: $table.receiptCounter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastPulledAtUtc => $composableBuilder(
    column: $table.lastPulledAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedServerTimeUtc => $composableBuilder(
    column: $table.lastSyncedServerTimeUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncedMonotonicMs => $composableBuilder(
    column: $table.lastSyncedMonotonicMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get disconnectionThreshold => $composableBuilder(
    column: $table.disconnectionThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxOverdueWeeks => $composableBuilder(
    column: $table.maxOverdueWeeks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxOfflineCashLimit => $composableBuilder(
    column: $table.maxOfflineCashLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxOfflineHoursLimit => $composableBuilder(
    column: $table.maxOfflineHoursLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasPendingChanges => $composableBuilder(
    column: $table.hasPendingChanges,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSessionConfigsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSessionConfigsTable> {
  $$LocalSessionConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get stationId =>
      $composableBuilder(column: $table.stationId, builder: (column) => column);

  GeneratedColumn<String> get stationName => $composableBuilder(
    column: $table.stationName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stationPhone => $composableBuilder(
    column: $table.stationPhone,
    builder: (column) => column,
  );

  GeneratedColumn<int> get activeBillingCycleId => $composableBuilder(
    column: $table.activeBillingCycleId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activeCycleName => $composableBuilder(
    column: $table.activeCycleName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get activeLockedKwhPrice => $composableBuilder(
    column: $table.activeLockedKwhPrice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get userFullName => $composableBuilder(
    column: $table.userFullName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get userRole =>
      $composableBuilder(column: $table.userRole, builder: (column) => column);

  GeneratedColumn<bool> get isUserActive => $composableBuilder(
    column: $table.isUserActive,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get receiptCounter => $composableBuilder(
    column: $table.receiptCounter,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastPulledAtUtc => $composableBuilder(
    column: $table.lastPulledAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSyncedServerTimeUtc => $composableBuilder(
    column: $table.lastSyncedServerTimeUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSyncedMonotonicMs => $composableBuilder(
    column: $table.lastSyncedMonotonicMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get disconnectionThreshold => $composableBuilder(
    column: $table.disconnectionThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxOverdueWeeks => $composableBuilder(
    column: $table.maxOverdueWeeks,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxOfflineCashLimit => $composableBuilder(
    column: $table.maxOfflineCashLimit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxOfflineHoursLimit => $composableBuilder(
    column: $table.maxOfflineHoursLimit,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasPendingChanges => $composableBuilder(
    column: $table.hasPendingChanges,
    builder: (column) => column,
  );
}

class $$LocalSessionConfigsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSessionConfigsTable,
          LocalSessionConfig,
          $$LocalSessionConfigsTableFilterComposer,
          $$LocalSessionConfigsTableOrderingComposer,
          $$LocalSessionConfigsTableAnnotationComposer,
          $$LocalSessionConfigsTableCreateCompanionBuilder,
          $$LocalSessionConfigsTableUpdateCompanionBuilder,
          (
            LocalSessionConfig,
            BaseReferences<
              _$AppDatabase,
              $LocalSessionConfigsTable,
              LocalSessionConfig
            >,
          ),
          LocalSessionConfig,
          PrefetchHooks Function()
        > {
  $$LocalSessionConfigsTableTableManager(
    _$AppDatabase db,
    $LocalSessionConfigsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSessionConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSessionConfigsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalSessionConfigsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> stationId = const Value.absent(),
                Value<String> stationName = const Value.absent(),
                Value<String> stationPhone = const Value.absent(),
                Value<int?> activeBillingCycleId = const Value.absent(),
                Value<String?> activeCycleName = const Value.absent(),
                Value<int> activeLockedKwhPrice = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<String> userFullName = const Value.absent(),
                Value<int> userRole = const Value.absent(),
                Value<bool> isUserActive = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> receiptCounter = const Value.absent(),
                Value<DateTime?> lastPulledAtUtc = const Value.absent(),
                Value<DateTime?> lastSyncedServerTimeUtc = const Value.absent(),
                Value<int?> lastSyncedMonotonicMs = const Value.absent(),
                Value<int> disconnectionThreshold = const Value.absent(),
                Value<int> maxOverdueWeeks = const Value.absent(),
                Value<int?> maxOfflineCashLimit = const Value.absent(),
                Value<int?> maxOfflineHoursLimit = const Value.absent(),
                Value<bool> hasPendingChanges = const Value.absent(),
              }) => LocalSessionConfigsCompanion(
                id: id,
                stationId: stationId,
                stationName: stationName,
                stationPhone: stationPhone,
                activeBillingCycleId: activeBillingCycleId,
                activeCycleName: activeCycleName,
                activeLockedKwhPrice: activeLockedKwhPrice,
                userId: userId,
                userFullName: userFullName,
                userRole: userRole,
                isUserActive: isUserActive,
                deviceId: deviceId,
                receiptCounter: receiptCounter,
                lastPulledAtUtc: lastPulledAtUtc,
                lastSyncedServerTimeUtc: lastSyncedServerTimeUtc,
                lastSyncedMonotonicMs: lastSyncedMonotonicMs,
                disconnectionThreshold: disconnectionThreshold,
                maxOverdueWeeks: maxOverdueWeeks,
                maxOfflineCashLimit: maxOfflineCashLimit,
                maxOfflineHoursLimit: maxOfflineHoursLimit,
                hasPendingChanges: hasPendingChanges,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int stationId,
                required String stationName,
                required String stationPhone,
                Value<int?> activeBillingCycleId = const Value.absent(),
                Value<String?> activeCycleName = const Value.absent(),
                Value<int> activeLockedKwhPrice = const Value.absent(),
                required int userId,
                required String userFullName,
                required int userRole,
                Value<bool> isUserActive = const Value.absent(),
                required String deviceId,
                Value<int> receiptCounter = const Value.absent(),
                Value<DateTime?> lastPulledAtUtc = const Value.absent(),
                Value<DateTime?> lastSyncedServerTimeUtc = const Value.absent(),
                Value<int?> lastSyncedMonotonicMs = const Value.absent(),
                Value<int> disconnectionThreshold = const Value.absent(),
                Value<int> maxOverdueWeeks = const Value.absent(),
                Value<int?> maxOfflineCashLimit = const Value.absent(),
                Value<int?> maxOfflineHoursLimit = const Value.absent(),
                Value<bool> hasPendingChanges = const Value.absent(),
              }) => LocalSessionConfigsCompanion.insert(
                id: id,
                stationId: stationId,
                stationName: stationName,
                stationPhone: stationPhone,
                activeBillingCycleId: activeBillingCycleId,
                activeCycleName: activeCycleName,
                activeLockedKwhPrice: activeLockedKwhPrice,
                userId: userId,
                userFullName: userFullName,
                userRole: userRole,
                isUserActive: isUserActive,
                deviceId: deviceId,
                receiptCounter: receiptCounter,
                lastPulledAtUtc: lastPulledAtUtc,
                lastSyncedServerTimeUtc: lastSyncedServerTimeUtc,
                lastSyncedMonotonicMs: lastSyncedMonotonicMs,
                disconnectionThreshold: disconnectionThreshold,
                maxOverdueWeeks: maxOverdueWeeks,
                maxOfflineCashLimit: maxOfflineCashLimit,
                maxOfflineHoursLimit: maxOfflineHoursLimit,
                hasPendingChanges: hasPendingChanges,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSessionConfigsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSessionConfigsTable,
      LocalSessionConfig,
      $$LocalSessionConfigsTableFilterComposer,
      $$LocalSessionConfigsTableOrderingComposer,
      $$LocalSessionConfigsTableAnnotationComposer,
      $$LocalSessionConfigsTableCreateCompanionBuilder,
      $$LocalSessionConfigsTableUpdateCompanionBuilder,
      (
        LocalSessionConfig,
        BaseReferences<
          _$AppDatabase,
          $LocalSessionConfigsTable,
          LocalSessionConfig
        >,
      ),
      LocalSessionConfig,
      PrefetchHooks Function()
    >;
typedef $$LocalSubscriptionPlansTableCreateCompanionBuilder =
    LocalSubscriptionPlansCompanion Function({
      Value<int> id,
      required String name,
      required int planType,
      Value<int?> customKwhPrice,
      Value<int?> fixedWeeklyAmount,
      Value<int> weeklyFixedFee,
      Value<int> minimumCharge,
      Value<int> discountAmount,
      Value<bool> isDefault,
      Value<bool> isActive,
    });
typedef $$LocalSubscriptionPlansTableUpdateCompanionBuilder =
    LocalSubscriptionPlansCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> planType,
      Value<int?> customKwhPrice,
      Value<int?> fixedWeeklyAmount,
      Value<int> weeklyFixedFee,
      Value<int> minimumCharge,
      Value<int> discountAmount,
      Value<bool> isDefault,
      Value<bool> isActive,
    });

class $$LocalSubscriptionPlansTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSubscriptionPlansTable> {
  $$LocalSubscriptionPlansTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get planType => $composableBuilder(
    column: $table.planType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get customKwhPrice => $composableBuilder(
    column: $table.customKwhPrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fixedWeeklyAmount => $composableBuilder(
    column: $table.fixedWeeklyAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weeklyFixedFee => $composableBuilder(
    column: $table.weeklyFixedFee,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minimumCharge => $composableBuilder(
    column: $table.minimumCharge,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalSubscriptionPlansTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSubscriptionPlansTable> {
  $$LocalSubscriptionPlansTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get planType => $composableBuilder(
    column: $table.planType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get customKwhPrice => $composableBuilder(
    column: $table.customKwhPrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fixedWeeklyAmount => $composableBuilder(
    column: $table.fixedWeeklyAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weeklyFixedFee => $composableBuilder(
    column: $table.weeklyFixedFee,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minimumCharge => $composableBuilder(
    column: $table.minimumCharge,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSubscriptionPlansTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSubscriptionPlansTable> {
  $$LocalSubscriptionPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get planType =>
      $composableBuilder(column: $table.planType, builder: (column) => column);

  GeneratedColumn<int> get customKwhPrice => $composableBuilder(
    column: $table.customKwhPrice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fixedWeeklyAmount => $composableBuilder(
    column: $table.fixedWeeklyAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weeklyFixedFee => $composableBuilder(
    column: $table.weeklyFixedFee,
    builder: (column) => column,
  );

  GeneratedColumn<int> get minimumCharge => $composableBuilder(
    column: $table.minimumCharge,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discountAmount => $composableBuilder(
    column: $table.discountAmount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);
}

class $$LocalSubscriptionPlansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSubscriptionPlansTable,
          LocalSubscriptionPlan,
          $$LocalSubscriptionPlansTableFilterComposer,
          $$LocalSubscriptionPlansTableOrderingComposer,
          $$LocalSubscriptionPlansTableAnnotationComposer,
          $$LocalSubscriptionPlansTableCreateCompanionBuilder,
          $$LocalSubscriptionPlansTableUpdateCompanionBuilder,
          (
            LocalSubscriptionPlan,
            BaseReferences<
              _$AppDatabase,
              $LocalSubscriptionPlansTable,
              LocalSubscriptionPlan
            >,
          ),
          LocalSubscriptionPlan,
          PrefetchHooks Function()
        > {
  $$LocalSubscriptionPlansTableTableManager(
    _$AppDatabase db,
    $LocalSubscriptionPlansTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSubscriptionPlansTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalSubscriptionPlansTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalSubscriptionPlansTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> planType = const Value.absent(),
                Value<int?> customKwhPrice = const Value.absent(),
                Value<int?> fixedWeeklyAmount = const Value.absent(),
                Value<int> weeklyFixedFee = const Value.absent(),
                Value<int> minimumCharge = const Value.absent(),
                Value<int> discountAmount = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => LocalSubscriptionPlansCompanion(
                id: id,
                name: name,
                planType: planType,
                customKwhPrice: customKwhPrice,
                fixedWeeklyAmount: fixedWeeklyAmount,
                weeklyFixedFee: weeklyFixedFee,
                minimumCharge: minimumCharge,
                discountAmount: discountAmount,
                isDefault: isDefault,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int planType,
                Value<int?> customKwhPrice = const Value.absent(),
                Value<int?> fixedWeeklyAmount = const Value.absent(),
                Value<int> weeklyFixedFee = const Value.absent(),
                Value<int> minimumCharge = const Value.absent(),
                Value<int> discountAmount = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => LocalSubscriptionPlansCompanion.insert(
                id: id,
                name: name,
                planType: planType,
                customKwhPrice: customKwhPrice,
                fixedWeeklyAmount: fixedWeeklyAmount,
                weeklyFixedFee: weeklyFixedFee,
                minimumCharge: minimumCharge,
                discountAmount: discountAmount,
                isDefault: isDefault,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSubscriptionPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSubscriptionPlansTable,
      LocalSubscriptionPlan,
      $$LocalSubscriptionPlansTableFilterComposer,
      $$LocalSubscriptionPlansTableOrderingComposer,
      $$LocalSubscriptionPlansTableAnnotationComposer,
      $$LocalSubscriptionPlansTableCreateCompanionBuilder,
      $$LocalSubscriptionPlansTableUpdateCompanionBuilder,
      (
        LocalSubscriptionPlan,
        BaseReferences<
          _$AppDatabase,
          $LocalSubscriptionPlansTable,
          LocalSubscriptionPlan
        >,
      ),
      LocalSubscriptionPlan,
      PrefetchHooks Function()
    >;
typedef $$LocalSubscribersTableCreateCompanionBuilder =
    LocalSubscribersCompanion Function({
      Value<int> id,
      required int zoneId,
      Value<String> zoneName,
      required int subscriptionPlanId,
      required int routeSequence,
      required String fullName,
      required String normalizedName,
      required String phone,
      Value<String?> previousPhone,
      Value<DateTime?> phoneUpdatedAtUtc,
      required String meterNumber,
      required double lastMeterReading,
      required int cachedBalance,
      required int serviceStatus,
      required DateTime updatedAtUtc,
    });
typedef $$LocalSubscribersTableUpdateCompanionBuilder =
    LocalSubscribersCompanion Function({
      Value<int> id,
      Value<int> zoneId,
      Value<String> zoneName,
      Value<int> subscriptionPlanId,
      Value<int> routeSequence,
      Value<String> fullName,
      Value<String> normalizedName,
      Value<String> phone,
      Value<String?> previousPhone,
      Value<DateTime?> phoneUpdatedAtUtc,
      Value<String> meterNumber,
      Value<double> lastMeterReading,
      Value<int> cachedBalance,
      Value<int> serviceStatus,
      Value<DateTime> updatedAtUtc,
    });

class $$LocalSubscribersTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSubscribersTable> {
  $$LocalSubscribersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneName => $composableBuilder(
    column: $table.zoneName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subscriptionPlanId => $composableBuilder(
    column: $table.subscriptionPlanId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get routeSequence => $composableBuilder(
    column: $table.routeSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousPhone => $composableBuilder(
    column: $table.previousPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get phoneUpdatedAtUtc => $composableBuilder(
    column: $table.phoneUpdatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meterNumber => $composableBuilder(
    column: $table.meterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lastMeterReading => $composableBuilder(
    column: $table.lastMeterReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cachedBalance => $composableBuilder(
    column: $table.cachedBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serviceStatus => $composableBuilder(
    column: $table.serviceStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalSubscribersTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSubscribersTable> {
  $$LocalSubscribersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneName => $composableBuilder(
    column: $table.zoneName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subscriptionPlanId => $composableBuilder(
    column: $table.subscriptionPlanId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get routeSequence => $composableBuilder(
    column: $table.routeSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousPhone => $composableBuilder(
    column: $table.previousPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get phoneUpdatedAtUtc => $composableBuilder(
    column: $table.phoneUpdatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meterNumber => $composableBuilder(
    column: $table.meterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lastMeterReading => $composableBuilder(
    column: $table.lastMeterReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cachedBalance => $composableBuilder(
    column: $table.cachedBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serviceStatus => $composableBuilder(
    column: $table.serviceStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSubscribersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSubscribersTable> {
  $$LocalSubscribersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<String> get zoneName =>
      $composableBuilder(column: $table.zoneName, builder: (column) => column);

  GeneratedColumn<int> get subscriptionPlanId => $composableBuilder(
    column: $table.subscriptionPlanId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get routeSequence => $composableBuilder(
    column: $table.routeSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get normalizedName => $composableBuilder(
    column: $table.normalizedName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get previousPhone => $composableBuilder(
    column: $table.previousPhone,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get phoneUpdatedAtUtc => $composableBuilder(
    column: $table.phoneUpdatedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get meterNumber => $composableBuilder(
    column: $table.meterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lastMeterReading => $composableBuilder(
    column: $table.lastMeterReading,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cachedBalance => $composableBuilder(
    column: $table.cachedBalance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serviceStatus => $composableBuilder(
    column: $table.serviceStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAtUtc => $composableBuilder(
    column: $table.updatedAtUtc,
    builder: (column) => column,
  );
}

class $$LocalSubscribersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSubscribersTable,
          LocalSubscriber,
          $$LocalSubscribersTableFilterComposer,
          $$LocalSubscribersTableOrderingComposer,
          $$LocalSubscribersTableAnnotationComposer,
          $$LocalSubscribersTableCreateCompanionBuilder,
          $$LocalSubscribersTableUpdateCompanionBuilder,
          (
            LocalSubscriber,
            BaseReferences<
              _$AppDatabase,
              $LocalSubscribersTable,
              LocalSubscriber
            >,
          ),
          LocalSubscriber,
          PrefetchHooks Function()
        > {
  $$LocalSubscribersTableTableManager(
    _$AppDatabase db,
    $LocalSubscribersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSubscribersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSubscribersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSubscribersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> zoneId = const Value.absent(),
                Value<String> zoneName = const Value.absent(),
                Value<int> subscriptionPlanId = const Value.absent(),
                Value<int> routeSequence = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String> normalizedName = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String?> previousPhone = const Value.absent(),
                Value<DateTime?> phoneUpdatedAtUtc = const Value.absent(),
                Value<String> meterNumber = const Value.absent(),
                Value<double> lastMeterReading = const Value.absent(),
                Value<int> cachedBalance = const Value.absent(),
                Value<int> serviceStatus = const Value.absent(),
                Value<DateTime> updatedAtUtc = const Value.absent(),
              }) => LocalSubscribersCompanion(
                id: id,
                zoneId: zoneId,
                zoneName: zoneName,
                subscriptionPlanId: subscriptionPlanId,
                routeSequence: routeSequence,
                fullName: fullName,
                normalizedName: normalizedName,
                phone: phone,
                previousPhone: previousPhone,
                phoneUpdatedAtUtc: phoneUpdatedAtUtc,
                meterNumber: meterNumber,
                lastMeterReading: lastMeterReading,
                cachedBalance: cachedBalance,
                serviceStatus: serviceStatus,
                updatedAtUtc: updatedAtUtc,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int zoneId,
                Value<String> zoneName = const Value.absent(),
                required int subscriptionPlanId,
                required int routeSequence,
                required String fullName,
                required String normalizedName,
                required String phone,
                Value<String?> previousPhone = const Value.absent(),
                Value<DateTime?> phoneUpdatedAtUtc = const Value.absent(),
                required String meterNumber,
                required double lastMeterReading,
                required int cachedBalance,
                required int serviceStatus,
                required DateTime updatedAtUtc,
              }) => LocalSubscribersCompanion.insert(
                id: id,
                zoneId: zoneId,
                zoneName: zoneName,
                subscriptionPlanId: subscriptionPlanId,
                routeSequence: routeSequence,
                fullName: fullName,
                normalizedName: normalizedName,
                phone: phone,
                previousPhone: previousPhone,
                phoneUpdatedAtUtc: phoneUpdatedAtUtc,
                meterNumber: meterNumber,
                lastMeterReading: lastMeterReading,
                cachedBalance: cachedBalance,
                serviceStatus: serviceStatus,
                updatedAtUtc: updatedAtUtc,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSubscribersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSubscribersTable,
      LocalSubscriber,
      $$LocalSubscribersTableFilterComposer,
      $$LocalSubscribersTableOrderingComposer,
      $$LocalSubscribersTableAnnotationComposer,
      $$LocalSubscribersTableCreateCompanionBuilder,
      $$LocalSubscribersTableUpdateCompanionBuilder,
      (
        LocalSubscriber,
        BaseReferences<_$AppDatabase, $LocalSubscribersTable, LocalSubscriber>,
      ),
      LocalSubscriber,
      PrefetchHooks Function()
    >;
typedef $$LocalReadingsQueueTableCreateCompanionBuilder =
    LocalReadingsQueueCompanion Function({
      required String clientUuid,
      required int subscriberId,
      Value<int?> billingCycleId,
      required double previousReading,
      required double currentReading,
      required double consumption,
      required int readingStatus,
      required int estimatedAmount,
      Value<String?> notes,
      required DateTime readAtUtc,
      required String deviceId,
      Value<int> syncStatus,
      Value<int> rowid,
    });
typedef $$LocalReadingsQueueTableUpdateCompanionBuilder =
    LocalReadingsQueueCompanion Function({
      Value<String> clientUuid,
      Value<int> subscriberId,
      Value<int?> billingCycleId,
      Value<double> previousReading,
      Value<double> currentReading,
      Value<double> consumption,
      Value<int> readingStatus,
      Value<int> estimatedAmount,
      Value<String?> notes,
      Value<DateTime> readAtUtc,
      Value<String> deviceId,
      Value<int> syncStatus,
      Value<int> rowid,
    });

class $$LocalReadingsQueueTableFilterComposer
    extends Composer<_$AppDatabase, $LocalReadingsQueueTable> {
  $$LocalReadingsQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get billingCycleId => $composableBuilder(
    column: $table.billingCycleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get previousReading => $composableBuilder(
    column: $table.previousReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get currentReading => $composableBuilder(
    column: $table.currentReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get consumption => $composableBuilder(
    column: $table.consumption,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedAmount => $composableBuilder(
    column: $table.estimatedAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAtUtc => $composableBuilder(
    column: $table.readAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalReadingsQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalReadingsQueueTable> {
  $$LocalReadingsQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billingCycleId => $composableBuilder(
    column: $table.billingCycleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get previousReading => $composableBuilder(
    column: $table.previousReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get currentReading => $composableBuilder(
    column: $table.currentReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get consumption => $composableBuilder(
    column: $table.consumption,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedAmount => $composableBuilder(
    column: $table.estimatedAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAtUtc => $composableBuilder(
    column: $table.readAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalReadingsQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalReadingsQueueTable> {
  $$LocalReadingsQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get billingCycleId => $composableBuilder(
    column: $table.billingCycleId,
    builder: (column) => column,
  );

  GeneratedColumn<double> get previousReading => $composableBuilder(
    column: $table.previousReading,
    builder: (column) => column,
  );

  GeneratedColumn<double> get currentReading => $composableBuilder(
    column: $table.currentReading,
    builder: (column) => column,
  );

  GeneratedColumn<double> get consumption => $composableBuilder(
    column: $table.consumption,
    builder: (column) => column,
  );

  GeneratedColumn<int> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get estimatedAmount => $composableBuilder(
    column: $table.estimatedAmount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<DateTime> get readAtUtc =>
      $composableBuilder(column: $table.readAtUtc, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$LocalReadingsQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalReadingsQueueTable,
          LocalReadingsQueueData,
          $$LocalReadingsQueueTableFilterComposer,
          $$LocalReadingsQueueTableOrderingComposer,
          $$LocalReadingsQueueTableAnnotationComposer,
          $$LocalReadingsQueueTableCreateCompanionBuilder,
          $$LocalReadingsQueueTableUpdateCompanionBuilder,
          (
            LocalReadingsQueueData,
            BaseReferences<
              _$AppDatabase,
              $LocalReadingsQueueTable,
              LocalReadingsQueueData
            >,
          ),
          LocalReadingsQueueData,
          PrefetchHooks Function()
        > {
  $$LocalReadingsQueueTableTableManager(
    _$AppDatabase db,
    $LocalReadingsQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalReadingsQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalReadingsQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalReadingsQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientUuid = const Value.absent(),
                Value<int> subscriberId = const Value.absent(),
                Value<int?> billingCycleId = const Value.absent(),
                Value<double> previousReading = const Value.absent(),
                Value<double> currentReading = const Value.absent(),
                Value<double> consumption = const Value.absent(),
                Value<int> readingStatus = const Value.absent(),
                Value<int> estimatedAmount = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<DateTime> readAtUtc = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalReadingsQueueCompanion(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                billingCycleId: billingCycleId,
                previousReading: previousReading,
                currentReading: currentReading,
                consumption: consumption,
                readingStatus: readingStatus,
                estimatedAmount: estimatedAmount,
                notes: notes,
                readAtUtc: readAtUtc,
                deviceId: deviceId,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientUuid,
                required int subscriberId,
                Value<int?> billingCycleId = const Value.absent(),
                required double previousReading,
                required double currentReading,
                required double consumption,
                required int readingStatus,
                required int estimatedAmount,
                Value<String?> notes = const Value.absent(),
                required DateTime readAtUtc,
                required String deviceId,
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalReadingsQueueCompanion.insert(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                billingCycleId: billingCycleId,
                previousReading: previousReading,
                currentReading: currentReading,
                consumption: consumption,
                readingStatus: readingStatus,
                estimatedAmount: estimatedAmount,
                notes: notes,
                readAtUtc: readAtUtc,
                deviceId: deviceId,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalReadingsQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalReadingsQueueTable,
      LocalReadingsQueueData,
      $$LocalReadingsQueueTableFilterComposer,
      $$LocalReadingsQueueTableOrderingComposer,
      $$LocalReadingsQueueTableAnnotationComposer,
      $$LocalReadingsQueueTableCreateCompanionBuilder,
      $$LocalReadingsQueueTableUpdateCompanionBuilder,
      (
        LocalReadingsQueueData,
        BaseReferences<
          _$AppDatabase,
          $LocalReadingsQueueTable,
          LocalReadingsQueueData
        >,
      ),
      LocalReadingsQueueData,
      PrefetchHooks Function()
    >;
typedef $$LocalPaymentsQueueTableCreateCompanionBuilder =
    LocalPaymentsQueueCompanion Function({
      required String clientReceiptUuid,
      required String localReceiptCode,
      required int subscriberId,
      required int collectedByUserId,
      required String deviceId,
      required int amountPaid,
      Value<int> printCount,
      Value<int> status,
      required DateTime collectedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });
typedef $$LocalPaymentsQueueTableUpdateCompanionBuilder =
    LocalPaymentsQueueCompanion Function({
      Value<String> clientReceiptUuid,
      Value<String> localReceiptCode,
      Value<int> subscriberId,
      Value<int> collectedByUserId,
      Value<String> deviceId,
      Value<int> amountPaid,
      Value<int> printCount,
      Value<int> status,
      Value<DateTime> collectedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });

class $$LocalPaymentsQueueTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPaymentsQueueTable> {
  $$LocalPaymentsQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientReceiptUuid => $composableBuilder(
    column: $table.clientReceiptUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localReceiptCode => $composableBuilder(
    column: $table.localReceiptCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get collectedByUserId => $composableBuilder(
    column: $table.collectedByUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get printCount => $composableBuilder(
    column: $table.printCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get collectedAtUtc => $composableBuilder(
    column: $table.collectedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPaymentsQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPaymentsQueueTable> {
  $$LocalPaymentsQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientReceiptUuid => $composableBuilder(
    column: $table.clientReceiptUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localReceiptCode => $composableBuilder(
    column: $table.localReceiptCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get collectedByUserId => $composableBuilder(
    column: $table.collectedByUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get printCount => $composableBuilder(
    column: $table.printCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get collectedAtUtc => $composableBuilder(
    column: $table.collectedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPaymentsQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPaymentsQueueTable> {
  $$LocalPaymentsQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientReceiptUuid => $composableBuilder(
    column: $table.clientReceiptUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localReceiptCode => $composableBuilder(
    column: $table.localReceiptCode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get collectedByUserId => $composableBuilder(
    column: $table.collectedByUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get printCount => $composableBuilder(
    column: $table.printCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get collectedAtUtc => $composableBuilder(
    column: $table.collectedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$LocalPaymentsQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPaymentsQueueTable,
          LocalPaymentsQueueData,
          $$LocalPaymentsQueueTableFilterComposer,
          $$LocalPaymentsQueueTableOrderingComposer,
          $$LocalPaymentsQueueTableAnnotationComposer,
          $$LocalPaymentsQueueTableCreateCompanionBuilder,
          $$LocalPaymentsQueueTableUpdateCompanionBuilder,
          (
            LocalPaymentsQueueData,
            BaseReferences<
              _$AppDatabase,
              $LocalPaymentsQueueTable,
              LocalPaymentsQueueData
            >,
          ),
          LocalPaymentsQueueData,
          PrefetchHooks Function()
        > {
  $$LocalPaymentsQueueTableTableManager(
    _$AppDatabase db,
    $LocalPaymentsQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPaymentsQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPaymentsQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPaymentsQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientReceiptUuid = const Value.absent(),
                Value<String> localReceiptCode = const Value.absent(),
                Value<int> subscriberId = const Value.absent(),
                Value<int> collectedByUserId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> amountPaid = const Value.absent(),
                Value<int> printCount = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<DateTime> collectedAtUtc = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPaymentsQueueCompanion(
                clientReceiptUuid: clientReceiptUuid,
                localReceiptCode: localReceiptCode,
                subscriberId: subscriberId,
                collectedByUserId: collectedByUserId,
                deviceId: deviceId,
                amountPaid: amountPaid,
                printCount: printCount,
                status: status,
                collectedAtUtc: collectedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientReceiptUuid,
                required String localReceiptCode,
                required int subscriberId,
                required int collectedByUserId,
                required String deviceId,
                required int amountPaid,
                Value<int> printCount = const Value.absent(),
                Value<int> status = const Value.absent(),
                required DateTime collectedAtUtc,
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPaymentsQueueCompanion.insert(
                clientReceiptUuid: clientReceiptUuid,
                localReceiptCode: localReceiptCode,
                subscriberId: subscriberId,
                collectedByUserId: collectedByUserId,
                deviceId: deviceId,
                amountPaid: amountPaid,
                printCount: printCount,
                status: status,
                collectedAtUtc: collectedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPaymentsQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPaymentsQueueTable,
      LocalPaymentsQueueData,
      $$LocalPaymentsQueueTableFilterComposer,
      $$LocalPaymentsQueueTableOrderingComposer,
      $$LocalPaymentsQueueTableAnnotationComposer,
      $$LocalPaymentsQueueTableCreateCompanionBuilder,
      $$LocalPaymentsQueueTableUpdateCompanionBuilder,
      (
        LocalPaymentsQueueData,
        BaseReferences<
          _$AppDatabase,
          $LocalPaymentsQueueTable,
          LocalPaymentsQueueData
        >,
      ),
      LocalPaymentsQueueData,
      PrefetchHooks Function()
    >;
typedef $$LocalPhoneUpdatesQueueTableCreateCompanionBuilder =
    LocalPhoneUpdatesQueueCompanion Function({
      required String clientUuid,
      required int subscriberId,
      required String oldPhone,
      required String newPhone,
      required String reason,
      required String deviceId,
      required DateTime changedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });
typedef $$LocalPhoneUpdatesQueueTableUpdateCompanionBuilder =
    LocalPhoneUpdatesQueueCompanion Function({
      Value<String> clientUuid,
      Value<int> subscriberId,
      Value<String> oldPhone,
      Value<String> newPhone,
      Value<String> reason,
      Value<String> deviceId,
      Value<DateTime> changedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });

class $$LocalPhoneUpdatesQueueTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPhoneUpdatesQueueTable> {
  $$LocalPhoneUpdatesQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get oldPhone => $composableBuilder(
    column: $table.oldPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newPhone => $composableBuilder(
    column: $table.newPhone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get changedAtUtc => $composableBuilder(
    column: $table.changedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPhoneUpdatesQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPhoneUpdatesQueueTable> {
  $$LocalPhoneUpdatesQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get oldPhone => $composableBuilder(
    column: $table.oldPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newPhone => $composableBuilder(
    column: $table.newPhone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get changedAtUtc => $composableBuilder(
    column: $table.changedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPhoneUpdatesQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPhoneUpdatesQueueTable> {
  $$LocalPhoneUpdatesQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get oldPhone =>
      $composableBuilder(column: $table.oldPhone, builder: (column) => column);

  GeneratedColumn<String> get newPhone =>
      $composableBuilder(column: $table.newPhone, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<DateTime> get changedAtUtc => $composableBuilder(
    column: $table.changedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$LocalPhoneUpdatesQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPhoneUpdatesQueueTable,
          LocalPhoneUpdatesQueueData,
          $$LocalPhoneUpdatesQueueTableFilterComposer,
          $$LocalPhoneUpdatesQueueTableOrderingComposer,
          $$LocalPhoneUpdatesQueueTableAnnotationComposer,
          $$LocalPhoneUpdatesQueueTableCreateCompanionBuilder,
          $$LocalPhoneUpdatesQueueTableUpdateCompanionBuilder,
          (
            LocalPhoneUpdatesQueueData,
            BaseReferences<
              _$AppDatabase,
              $LocalPhoneUpdatesQueueTable,
              LocalPhoneUpdatesQueueData
            >,
          ),
          LocalPhoneUpdatesQueueData,
          PrefetchHooks Function()
        > {
  $$LocalPhoneUpdatesQueueTableTableManager(
    _$AppDatabase db,
    $LocalPhoneUpdatesQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPhoneUpdatesQueueTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalPhoneUpdatesQueueTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalPhoneUpdatesQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientUuid = const Value.absent(),
                Value<int> subscriberId = const Value.absent(),
                Value<String> oldPhone = const Value.absent(),
                Value<String> newPhone = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<DateTime> changedAtUtc = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPhoneUpdatesQueueCompanion(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                oldPhone: oldPhone,
                newPhone: newPhone,
                reason: reason,
                deviceId: deviceId,
                changedAtUtc: changedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientUuid,
                required int subscriberId,
                required String oldPhone,
                required String newPhone,
                required String reason,
                required String deviceId,
                required DateTime changedAtUtc,
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPhoneUpdatesQueueCompanion.insert(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                oldPhone: oldPhone,
                newPhone: newPhone,
                reason: reason,
                deviceId: deviceId,
                changedAtUtc: changedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPhoneUpdatesQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPhoneUpdatesQueueTable,
      LocalPhoneUpdatesQueueData,
      $$LocalPhoneUpdatesQueueTableFilterComposer,
      $$LocalPhoneUpdatesQueueTableOrderingComposer,
      $$LocalPhoneUpdatesQueueTableAnnotationComposer,
      $$LocalPhoneUpdatesQueueTableCreateCompanionBuilder,
      $$LocalPhoneUpdatesQueueTableUpdateCompanionBuilder,
      (
        LocalPhoneUpdatesQueueData,
        BaseReferences<
          _$AppDatabase,
          $LocalPhoneUpdatesQueueTable,
          LocalPhoneUpdatesQueueData
        >,
      ),
      LocalPhoneUpdatesQueueData,
      PrefetchHooks Function()
    >;
typedef $$LocalMeterReplacementsQueueTableCreateCompanionBuilder =
    LocalMeterReplacementsQueueCompanion Function({
      required String clientUuid,
      required int subscriberId,
      required String oldMeterNumber,
      required String newMeterNumber,
      required int replacementType,
      required double oldMeterFinalReading,
      required double newMeterInitialReading,
      required String reason,
      required String deviceId,
      required DateTime replacedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });
typedef $$LocalMeterReplacementsQueueTableUpdateCompanionBuilder =
    LocalMeterReplacementsQueueCompanion Function({
      Value<String> clientUuid,
      Value<int> subscriberId,
      Value<String> oldMeterNumber,
      Value<String> newMeterNumber,
      Value<int> replacementType,
      Value<double> oldMeterFinalReading,
      Value<double> newMeterInitialReading,
      Value<String> reason,
      Value<String> deviceId,
      Value<DateTime> replacedAtUtc,
      Value<int> syncStatus,
      Value<int> rowid,
    });

class $$LocalMeterReplacementsQueueTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMeterReplacementsQueueTable> {
  $$LocalMeterReplacementsQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get oldMeterNumber => $composableBuilder(
    column: $table.oldMeterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newMeterNumber => $composableBuilder(
    column: $table.newMeterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get replacementType => $composableBuilder(
    column: $table.replacementType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get oldMeterFinalReading => $composableBuilder(
    column: $table.oldMeterFinalReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get newMeterInitialReading => $composableBuilder(
    column: $table.newMeterInitialReading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get replacedAtUtc => $composableBuilder(
    column: $table.replacedAtUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalMeterReplacementsQueueTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMeterReplacementsQueueTable> {
  $$LocalMeterReplacementsQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get oldMeterNumber => $composableBuilder(
    column: $table.oldMeterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newMeterNumber => $composableBuilder(
    column: $table.newMeterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get replacementType => $composableBuilder(
    column: $table.replacementType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get oldMeterFinalReading => $composableBuilder(
    column: $table.oldMeterFinalReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get newMeterInitialReading => $composableBuilder(
    column: $table.newMeterInitialReading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get replacedAtUtc => $composableBuilder(
    column: $table.replacedAtUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalMeterReplacementsQueueTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMeterReplacementsQueueTable> {
  $$LocalMeterReplacementsQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subscriberId => $composableBuilder(
    column: $table.subscriberId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get oldMeterNumber => $composableBuilder(
    column: $table.oldMeterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get newMeterNumber => $composableBuilder(
    column: $table.newMeterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get replacementType => $composableBuilder(
    column: $table.replacementType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get oldMeterFinalReading => $composableBuilder(
    column: $table.oldMeterFinalReading,
    builder: (column) => column,
  );

  GeneratedColumn<double> get newMeterInitialReading => $composableBuilder(
    column: $table.newMeterInitialReading,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<DateTime> get replacedAtUtc => $composableBuilder(
    column: $table.replacedAtUtc,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );
}

class $$LocalMeterReplacementsQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMeterReplacementsQueueTable,
          LocalMeterReplacementsQueueData,
          $$LocalMeterReplacementsQueueTableFilterComposer,
          $$LocalMeterReplacementsQueueTableOrderingComposer,
          $$LocalMeterReplacementsQueueTableAnnotationComposer,
          $$LocalMeterReplacementsQueueTableCreateCompanionBuilder,
          $$LocalMeterReplacementsQueueTableUpdateCompanionBuilder,
          (
            LocalMeterReplacementsQueueData,
            BaseReferences<
              _$AppDatabase,
              $LocalMeterReplacementsQueueTable,
              LocalMeterReplacementsQueueData
            >,
          ),
          LocalMeterReplacementsQueueData,
          PrefetchHooks Function()
        > {
  $$LocalMeterReplacementsQueueTableTableManager(
    _$AppDatabase db,
    $LocalMeterReplacementsQueueTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMeterReplacementsQueueTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$LocalMeterReplacementsQueueTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$LocalMeterReplacementsQueueTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> clientUuid = const Value.absent(),
                Value<int> subscriberId = const Value.absent(),
                Value<String> oldMeterNumber = const Value.absent(),
                Value<String> newMeterNumber = const Value.absent(),
                Value<int> replacementType = const Value.absent(),
                Value<double> oldMeterFinalReading = const Value.absent(),
                Value<double> newMeterInitialReading = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<DateTime> replacedAtUtc = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMeterReplacementsQueueCompanion(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                oldMeterNumber: oldMeterNumber,
                newMeterNumber: newMeterNumber,
                replacementType: replacementType,
                oldMeterFinalReading: oldMeterFinalReading,
                newMeterInitialReading: newMeterInitialReading,
                reason: reason,
                deviceId: deviceId,
                replacedAtUtc: replacedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String clientUuid,
                required int subscriberId,
                required String oldMeterNumber,
                required String newMeterNumber,
                required int replacementType,
                required double oldMeterFinalReading,
                required double newMeterInitialReading,
                required String reason,
                required String deviceId,
                required DateTime replacedAtUtc,
                Value<int> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalMeterReplacementsQueueCompanion.insert(
                clientUuid: clientUuid,
                subscriberId: subscriberId,
                oldMeterNumber: oldMeterNumber,
                newMeterNumber: newMeterNumber,
                replacementType: replacementType,
                oldMeterFinalReading: oldMeterFinalReading,
                newMeterInitialReading: newMeterInitialReading,
                reason: reason,
                deviceId: deviceId,
                replacedAtUtc: replacedAtUtc,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMeterReplacementsQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMeterReplacementsQueueTable,
      LocalMeterReplacementsQueueData,
      $$LocalMeterReplacementsQueueTableFilterComposer,
      $$LocalMeterReplacementsQueueTableOrderingComposer,
      $$LocalMeterReplacementsQueueTableAnnotationComposer,
      $$LocalMeterReplacementsQueueTableCreateCompanionBuilder,
      $$LocalMeterReplacementsQueueTableUpdateCompanionBuilder,
      (
        LocalMeterReplacementsQueueData,
        BaseReferences<
          _$AppDatabase,
          $LocalMeterReplacementsQueueTable,
          LocalMeterReplacementsQueueData
        >,
      ),
      LocalMeterReplacementsQueueData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalSessionConfigsTableTableManager get localSessionConfigs =>
      $$LocalSessionConfigsTableTableManager(_db, _db.localSessionConfigs);
  $$LocalSubscriptionPlansTableTableManager get localSubscriptionPlans =>
      $$LocalSubscriptionPlansTableTableManager(
        _db,
        _db.localSubscriptionPlans,
      );
  $$LocalSubscribersTableTableManager get localSubscribers =>
      $$LocalSubscribersTableTableManager(_db, _db.localSubscribers);
  $$LocalReadingsQueueTableTableManager get localReadingsQueue =>
      $$LocalReadingsQueueTableTableManager(_db, _db.localReadingsQueue);
  $$LocalPaymentsQueueTableTableManager get localPaymentsQueue =>
      $$LocalPaymentsQueueTableTableManager(_db, _db.localPaymentsQueue);
  $$LocalPhoneUpdatesQueueTableTableManager get localPhoneUpdatesQueue =>
      $$LocalPhoneUpdatesQueueTableTableManager(
        _db,
        _db.localPhoneUpdatesQueue,
      );
  $$LocalMeterReplacementsQueueTableTableManager
  get localMeterReplacementsQueue =>
      $$LocalMeterReplacementsQueueTableTableManager(
        _db,
        _db.localMeterReplacementsQueue,
      );
}
