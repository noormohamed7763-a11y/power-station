import 'dart:collection';

import '../../../core/constants/domain_enums.dart';

final class EmployeeCustodySummary {
  const EmployeeCustodySummary({
    required this.employeeUserId,
    required this.fullName,
    required this.phone,
    required this.isActive,
    required this.unsettledCustodyAmount,
    required this.unsettledReceiptsCount,
    required this.pendingCancellationsCount,
    this.lastSyncAtUtc,
  });

  final int employeeUserId;
  final String fullName;
  final String phone;
  final bool isActive;
  final DateTime? lastSyncAtUtc;
  final int unsettledCustodyAmount;
  final int unsettledReceiptsCount;
  final int pendingCancellationsCount;
}

final class PendingCancellationItem {
  const PendingCancellationItem({
    required this.paymentId,
    required this.localReceiptCode,
    required this.subscriberId,
    required this.collectedByUserId,
    required this.amountPaid,
    required this.collectedAtUtc,
    this.cancellationReason,
  });

  final int paymentId;
  final String localReceiptCode;
  final int subscriberId;
  final int collectedByUserId;
  final int amountPaid;
  final String? cancellationReason;
  final DateTime collectedAtUtc;
}

final class DisconnectionCandidateItem {
  const DisconnectionCandidateItem({
    required this.subscriberId,
    required this.fullName,
    required this.phone,
    required this.meterNumber,
    required this.cachedBalance,
    required this.unpaidOverdueWeeks,
    required this.exceedsDebtThreshold,
    required this.exceedsOverdueWeeks,
  });

  final int subscriberId;
  final String fullName;
  final String phone;
  final String meterNumber;
  final int cachedBalance;
  final int unpaidOverdueWeeks;
  final bool exceedsDebtThreshold;
  final bool exceedsOverdueWeeks;

  String get triggerBadgeLabel => switch ((exceedsDebtThreshold, exceedsOverdueWeeks)) {
        (true, true) => 'كلا الشرطين',
        (true, false) => 'تجاوز سقف المديونية',
        (false, true) => 'تجاوز أسابيع التأخير',
        (false, false) => 'مستحق للفصل',
      };
}

final class ReadingAnomalyAlertItem {
  const ReadingAnomalyAlertItem({
    required this.readingId,
    required this.subscriberId,
    required this.subscriberName,
    required this.meterNumber,
    required this.readByUserId,
    required this.employeeName,
    required this.previousReading,
    required this.currentReading,
    required this.consumption,
    required this.anomalyType,
    required this.readAtUtc,
    this.anomalyNotes,
  });

  final int readingId;
  final int subscriberId;
  final String subscriberName;
  final String meterNumber;
  final int readByUserId;
  final String employeeName;
  final double previousReading;
  final double currentReading;
  final double consumption;
  final ReadingAnomalyType anomalyType;
  final String? anomalyNotes;
  final DateTime readAtUtc;
}

final class PhoneChangeAlertItem {
  const PhoneChangeAlertItem({
    required this.historyId,
    required this.subscriberId,
    required this.subscriberName,
    required this.meterNumber,
    required this.oldPhone,
    required this.newPhone,
    required this.changedByUserId,
    required this.employeeName,
    required this.reason,
    required this.changedAtUtc,
  });

  final int historyId;
  final int subscriberId;
  final String subscriberName;
  final String meterNumber;
  final String oldPhone;
  final String newPhone;
  final int changedByUserId;
  final String employeeName;
  final String reason;
  final DateTime changedAtUtc;
}

final class MeterReplacementAlertItem {
  const MeterReplacementAlertItem({
    required this.replacementId,
    required this.subscriberId,
    required this.subscriberName,
    required this.oldMeterNumber,
    required this.newMeterNumber,
    required this.replacementType,
    required this.oldMeterFinalReading,
    required this.newMeterInitialReading,
    required this.replacedByUserId,
    required this.employeeName,
    required this.reason,
    required this.replacedAtUtc,
  });

  final int replacementId;
  final int subscriberId;
  final String subscriberName;
  final String oldMeterNumber;
  final String newMeterNumber;
  final MeterReplacementType replacementType;
  final double oldMeterFinalReading;
  final double newMeterInitialReading;
  final int replacedByUserId;
  final String employeeName;
  final String reason;
  final DateTime replacedAtUtc;
}

final class FieldAlertsSnapshot {
  FieldAlertsSnapshot({
    List<ReadingAnomalyAlertItem> consumptionAnomalies = const <ReadingAnomalyAlertItem>[],
    List<PhoneChangeAlertItem> phoneChanges = const <PhoneChangeAlertItem>[],
    List<MeterReplacementAlertItem> meterReplacements = const <MeterReplacementAlertItem>[],
  })  : consumptionAnomalies =
            UnmodifiableListView<ReadingAnomalyAlertItem>(consumptionAnomalies),
        phoneChanges = UnmodifiableListView<PhoneChangeAlertItem>(phoneChanges),
        meterReplacements =
            UnmodifiableListView<MeterReplacementAlertItem>(meterReplacements);

  static final FieldAlertsSnapshot empty = FieldAlertsSnapshot();

  final UnmodifiableListView<ReadingAnomalyAlertItem> consumptionAnomalies;
  final UnmodifiableListView<PhoneChangeAlertItem> phoneChanges;
  final UnmodifiableListView<MeterReplacementAlertItem> meterReplacements;

  int get totalCount =>
      consumptionAnomalies.length + phoneChanges.length + meterReplacements.length;
}

final class SmsStatusSummary {
  const SmsStatusSummary({
    this.isSmsEnabled = false,
    this.sendPhoneChangeAlertToOldNumber = true,
    this.hasGatewayApiKey = false,
    this.isGatewayPaused = false,
    this.consecutiveFailures = 0,
    this.pendingCount = 0,
    this.claimedCount = 0,
    this.failedCount = 0,
    this.sentTodayCount = 0,
    this.lastHeartbeatUtc,
    this.alertMessageArabic,
  });

  static const SmsStatusSummary empty = SmsStatusSummary();

  final bool isSmsEnabled;
  final bool sendPhoneChangeAlertToOldNumber;
  final bool hasGatewayApiKey;
  final bool isGatewayPaused;
  final int consecutiveFailures;
  final int pendingCount;
  final int claimedCount;
  final int failedCount;
  final int sentTodayCount;
  final DateTime? lastHeartbeatUtc;
  final String? alertMessageArabic;
}

final class LicenseSummary {
  const LicenseSummary({
    required this.status,
    required this.expiresAtUtc,
    required this.daysRemaining,
    required this.isPerpetual,
    this.arabicNotice,
  });

  final LicenseStatus status;
  final DateTime expiresAtUtc;
  final int daysRemaining;
  final bool isPerpetual;
  final String? arabicNotice;

  bool get shouldShowWarningBanner =>
      status == LicenseStatus.gracePeriod ||
      (status == LicenseStatus.active && !isPerpetual && daysRemaining <= 7);

  bool get shouldShowCriticalBanner =>
      status == LicenseStatus.expired || status == LicenseStatus.suspended;
}

final class AdminDashboardSnapshot {
  AdminDashboardSnapshot({
    required this.totalUnsettledCustodyAmount,
    required List<EmployeeCustodySummary> employeeCustodies,
    List<PendingCancellationItem> pendingCancellations = const <PendingCancellationItem>[],
    List<DisconnectionCandidateItem> disconnectionList = const <DisconnectionCandidateItem>[],
    FieldAlertsSnapshot? fieldAlerts,
    SmsStatusSummary? smsStatus,
    this.license,
  })  : employeeCustodies = UnmodifiableListView<EmployeeCustodySummary>(employeeCustodies),
        pendingCancellations = UnmodifiableListView<PendingCancellationItem>(pendingCancellations),
        disconnectionList = UnmodifiableListView<DisconnectionCandidateItem>(disconnectionList),
        fieldAlerts = fieldAlerts ?? FieldAlertsSnapshot.empty,
        smsStatus = smsStatus ?? SmsStatusSummary.empty;

  final int totalUnsettledCustodyAmount;
  final UnmodifiableListView<EmployeeCustodySummary> employeeCustodies;
  final UnmodifiableListView<PendingCancellationItem> pendingCancellations;
  final UnmodifiableListView<DisconnectionCandidateItem> disconnectionList;
  final FieldAlertsSnapshot fieldAlerts;
  final SmsStatusSummary smsStatus;
  final LicenseSummary? license;
}

final class SettlementReceiptSummary {
  const SettlementReceiptSummary({
    required this.settlementId,
    required this.employeeUserId,
    required this.totalCollectedAmount,
    required this.receiptsCount,
    required this.settledAtUtc,
  });

  final int settlementId;
  final int employeeUserId;
  final int totalCollectedAmount;
  final int receiptsCount;
  final DateTime settledAtUtc;
}
