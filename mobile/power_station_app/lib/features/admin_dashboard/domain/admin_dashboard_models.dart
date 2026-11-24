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

final class AdminDashboardSnapshot {
  AdminDashboardSnapshot({
    required this.totalUnsettledCustodyAmount,
    required List<EmployeeCustodySummary> employeeCustodies,
  }) : employeeCustodies = UnmodifiableListView<EmployeeCustodySummary>(employeeCustodies);

  final int totalUnsettledCustodyAmount;
  final UnmodifiableListView<EmployeeCustodySummary> employeeCustodies;
}
