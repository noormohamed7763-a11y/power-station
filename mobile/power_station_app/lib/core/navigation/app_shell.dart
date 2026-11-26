import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/admin_dashboard/presentation/admin_dashboard_screen.dart';
import '../../features/admin_dashboard/presentation/admin_settings_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/collection/presentation/collection_controller.dart';
import '../../features/collection/presentation/quick_collection_screen.dart';
import '../../features/custody/presentation/custody_controller.dart';
import '../../features/custody/presentation/employee_custody_screen.dart';
import '../../features/field_reading/presentation/field_reading_screen.dart';
import '../../features/subscribers/presentation/subscribers_controller.dart';
import '../../features/subscribers/presentation/subscribers_screen.dart';
import '../../sync/offline_guardrail.dart';
import '../constants/domain_enums.dart';
import '../providers/app_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/sync_status_banner.dart';

final class _ShellTab {
  const _ShellTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Role-based responsive application shell (ZERO placeholder screens):
/// - Employee (3 tabs): التحصيل السريع, النزول الميداني, عهدتي والمزامنة
/// - Admin (4 tabs): لوحة المتابعة, التحصيل والقراءات, المشتركون, الإدارة
final class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.user,
    this.syncStatus,
    this.pendingSyncCount,
    this.onSyncNow,
  });

  final AuthSessionUser user;
  final SyncBannerStatus? syncStatus;
  final int? pendingSyncCount;
  final VoidCallback? onSyncNow;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends ConsumerState<AppShell> {
  int _selectedIndex = 0;
  bool _adminShowFieldReading = false;
  bool _isSyncing = false;
  SyncBannerStatus _liveStatus = SyncBannerStatus.synced;
  int _livePendingCount = 0;

  static const List<_ShellTab> _employeeTabs = <_ShellTab>[
    _ShellTab(
      label: 'التحصيل السريع',
      icon: Icons.payments_outlined,
      selectedIcon: Icons.payments,
    ),
    _ShellTab(
      label: 'النزول الميداني',
      icon: Icons.electric_meter_outlined,
      selectedIcon: Icons.electric_meter,
    ),
    _ShellTab(
      label: 'عهدتي والمزامنة',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
    ),
  ];

  static const List<_ShellTab> _adminTabs = <_ShellTab>[
    _ShellTab(
      label: 'لوحة المتابعة',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
    ),
    _ShellTab(
      label: 'التحصيل والقراءات',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
    ),
    _ShellTab(
      label: 'المشتركون',
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
    ),
    _ShellTab(
      label: 'الإدارة',
      icon: Icons.admin_panel_settings_outlined,
      selectedIcon: Icons.admin_panel_settings,
    ),
  ];

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_refreshBannerState);
  }

  List<_ShellTab> get _tabs =>
      widget.user.role == UserRole.admin ? _adminTabs : _employeeTabs;

  Future<void> _refreshBannerState() async {
    final db = ref.read(appDatabaseProvider);
    final int pendingReadings = (await db.readingQueueDao.getPendingReadings()).length;
    final int pendingPayments = (await db.paymentQueueDao.getPendingPayments()).length;
    final int pendingPhones = (await db.fieldHardeningDao.getPendingPhoneUpdates()).length;
    final int pendingReplacements =
        (await db.fieldHardeningDao.getPendingMeterReplacements()).length;
    final int totalPending =
        pendingReadings + pendingPayments + pendingPhones + pendingReplacements;

    final OfflineGuardrailDecision guardrail =
        await ref.read(collectionRepositoryProvider).evaluateCollectionEligibility();

    if (!mounted) {
      return;
    }

    setState(() {
      _livePendingCount = totalPending;
      if (_isSyncing) {
        _liveStatus = SyncBannerStatus.syncing;
      } else if (!guardrail.canCollectCash &&
          (guardrail.isCashCapExceeded || guardrail.isHoursCapExceeded || guardrail.isClockTampered)) {
        _liveStatus = SyncBannerStatus.capReached;
      } else if (totalPending > 0) {
        _liveStatus = SyncBannerStatus.pending;
      } else {
        _liveStatus = SyncBannerStatus.synced;
      }
    });
  }

  Future<void> _triggerManualSync() async {
    if (widget.onSyncNow != null) {
      widget.onSyncNow!();
      return;
    }

    setState(() {
      _isSyncing = true;
      _liveStatus = SyncBannerStatus.syncing;
    });

    try {
      await ref.read(syncEngineProvider).syncIfNeeded(force: true);
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
        ref.read(syncStateVersionProvider.notifier).state++;
        await _refreshBannerState();
        if (widget.user.role == UserRole.employee) {
          await ref.read(custodyControllerProvider.notifier).loadCustody(widget.user.userId);
        }
      }
    }
  }

  Future<void> _navigateToStreetCollection(
    int subscriberId,
    StreetReadingSnapshot snapshot,
  ) async {
    await ref.read(collectionControllerProvider.notifier).selectSubscriberById(
          subscriberId,
          readingSnapshot: snapshot,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      if (widget.user.role == UserRole.admin) {
        _selectedIndex = 1;
        _adminShowFieldReading = false;
      } else {
        _selectedIndex = 0;
      }
    });
  }

  Future<void> _openSubscriberLedgerFromDashboard(int subscriberId) async {
    await ref.read(subscribersControllerProvider.notifier).selectSubscriberById(subscriberId);
    if (!mounted) {
      return;
    }
    setState(() => _selectedIndex = 2);
  }

  Future<void> _collectForSubscriberFromDirectory(int subscriberId) async {
    await ref.read(collectionControllerProvider.notifier).selectSubscriberById(subscriberId);
    if (!mounted) {
      return;
    }
    setState(() {
      if (widget.user.role == UserRole.admin) {
        _selectedIndex = 1;
        _adminShowFieldReading = false;
      } else {
        _selectedIndex = 0;
      }
    });
  }

  Widget _buildTabBody(int safeIndex) {
    // Strict Role Isolation: Employee role can NEVER access Admin screens
    if (widget.user.role != UserRole.admin) {
      return switch (safeIndex) {
        0 => QuickCollectionScreen(onSyncRequested: _triggerManualSync),
        1 => FieldReadingScreen(onCollectImmediately: _navigateToStreetCollection),
        2 => EmployeeCustodyScreen(employeeUserId: widget.user.userId),
        _ => QuickCollectionScreen(onSyncRequested: _triggerManualSync),
      };
    }

    return switch (safeIndex) {
      0 => AdminDashboardScreen(onOpenSubscriberLedger: _openSubscriberLedgerFromDashboard),
      1 => Column(
          children: <Widget>[
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(value: false, label: Text('التحصيل السريع')),
                  ButtonSegment<bool>(value: true, label: Text('النزول الميداني')),
                ],
                selected: <bool>{_adminShowFieldReading},
                onSelectionChanged: (Set<bool> selection) {
                  setState(() => _adminShowFieldReading = selection.first);
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _adminShowFieldReading
                  ? FieldReadingScreen(onCollectImmediately: _navigateToStreetCollection)
                  : QuickCollectionScreen(onSyncRequested: _triggerManualSync),
            ),
          ],
        ),
      2 => SubscribersScreen(
            isAdmin: true,
            onCollectForSubscriber: _collectForSubscriberFromDirectory,
          ),
      3 => const AdminSettingsScreen(),
      _ => AdminDashboardScreen(onOpenSubscriberLedger: _openSubscriberLedgerFromDashboard),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(syncStateVersionProvider, (_, _) {
      _refreshBannerState();
    });

    final List<_ShellTab> tabs = _tabs;
    final int safeIndex = _selectedIndex >= tabs.length ? 0 : _selectedIndex;
    final _ShellTab currentTab = tabs[safeIndex];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isTablet = constraints.maxWidth >= 600;

        final Widget bodyContent = Column(
          children: <Widget>[
            SyncStatusBanner(
              status: widget.syncStatus ?? _liveStatus,
              pendingCount: widget.pendingSyncCount ?? _livePendingCount,
              onSyncNow: _triggerManualSync,
            ),
            Expanded(child: _buildTabBody(safeIndex)),
          ],
        );

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(
            title: Text(currentTab.label),
            actions: <Widget>[
              IconButton(
                tooltip: 'تسجيل الخروج',
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                icon: const Icon(Icons.logout, size: 20),
              ),
            ],
          ),
          body: isTablet
              ? Row(
                  children: <Widget>[
                    NavigationRail(
                      selectedIndex: safeIndex,
                      onDestinationSelected: (int index) {
                        setState(() => _selectedIndex = index);
                      },
                      backgroundColor: AppColors.surface,
                      labelType: NavigationRailLabelType.all,
                      indicatorColor: AppColors.primaryNavy.withValues(alpha: 0.10),
                      destinations: tabs
                          .map(
                            (_ShellTab tab) => NavigationRailDestination(
                              icon: Icon(tab.icon, color: AppColors.textSecondary),
                              selectedIcon: Icon(tab.selectedIcon, color: AppColors.primaryNavy),
                              label: Text(tab.label, style: AppTypography.caption),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const VerticalDivider(width: 1, thickness: 1, color: AppColors.border),
                    Expanded(child: bodyContent),
                  ],
                )
              : bodyContent,
          bottomNavigationBar: isTablet
              ? null
              : Container(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: AppColors.border, width: 1),
                    ),
                  ),
                  child: NavigationBar(
                    selectedIndex: safeIndex,
                    onDestinationSelected: (int index) {
                      setState(() => _selectedIndex = index);
                    },
                    destinations: tabs
                        .map(
                          (_ShellTab tab) => NavigationDestination(
                            icon: Icon(tab.icon, color: AppColors.textSecondary),
                            selectedIcon: Icon(tab.selectedIcon, color: AppColors.primaryNavy),
                            label: tab.label,
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
        );
      },
    );
  }
}
