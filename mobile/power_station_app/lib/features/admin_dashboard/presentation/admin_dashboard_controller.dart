import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/providers/app_providers.dart';
import '../domain/admin_dashboard_models.dart';

final AsyncNotifierProvider<AdminDashboardController, AdminDashboardSnapshot>
    adminDashboardControllerProvider =
    AsyncNotifierProvider<AdminDashboardController, AdminDashboardSnapshot>(
  AdminDashboardController.new,
);

final class AdminDashboardController extends AsyncNotifier<AdminDashboardSnapshot> {
  @override
  Future<AdminDashboardSnapshot> build() => _loadDashboard();

  Future<AdminDashboardSnapshot> _loadDashboard() async {
    final AppResult<AdminDashboardSnapshot> result =
        await ref.read(adminRepositoryProvider).fetchDashboard();

    return switch (result) {
      AppSuccess<AdminDashboardSnapshot>(:final AdminDashboardSnapshot data) => data,
      AppFailure<AdminDashboardSnapshot>(:final String message) => throw StateError(message),
    };
  }

  Future<void> refresh() async {
    state = const AsyncValue<AdminDashboardSnapshot>.loading();
    state = await AsyncValue.guard(_loadDashboard);
  }

  Future<AppResult<SettlementReceiptSummary>> settleCustody({
    required int employeeUserId,
    String? notes,
  }) async {
    final AppResult<SettlementReceiptSummary> result = await ref
        .read(adminRepositoryProvider)
        .settleEmployeeCustody(employeeUserId: employeeUserId, notes: notes);

    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }

  Future<AppResult<void>> approveCancellation(int paymentId) async {
    final AppResult<void> result =
        await ref.read(adminRepositoryProvider).approvePaymentCancellation(paymentId);

    if (result.isSuccess) {
      await refresh();
    }
    return result;
  }
}
