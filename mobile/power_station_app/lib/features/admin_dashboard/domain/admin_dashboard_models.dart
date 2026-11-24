import 'dart:collection';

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

final class AdminDashboardSnapshot {
  AdminDashboardSnapshot({
    required this.totalUnsettledCustodyAmount,
    required List<EmployeeCustodySummary> employeeCustodies,
    List<PendingCancellationItem> pendingCancellations = const <PendingCancellationItem>[],
    List<DisconnectionCandidateItem> disconnectionList = const <DisconnectionCandidateItem>[],
  })  : employeeCustodies = UnmodifiableListView<EmployeeCustodySummary>(employeeCustodies),
        pendingCancellations = UnmodifiableListView<PendingCancellationItem>(pendingCancellations),
        disconnectionList = UnmodifiableListView<DisconnectionCandidateItem>(disconnectionList);

  final int totalUnsettledCustodyAmount;
  final UnmodifiableListView<EmployeeCustodySummary> employeeCustodies;
  final UnmodifiableListView<PendingCancellationItem> pendingCancellations;
  final UnmodifiableListView<DisconnectionCandidateItem> disconnectionList;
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
