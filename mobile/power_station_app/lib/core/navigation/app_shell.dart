import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../constants/domain_enums.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/section_card.dart';
import '../widgets/sync_status_banner.dart';

final class _ShellTab {
  const _ShellTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.description,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String description;
}

/// Role-based responsive application shell:
/// - Employee (3 tabs): التحصيل السريع, النزول الميداني, عهدتي والمزامنة
/// - Admin (4 tabs): لوحة المتابعة, التحصيل والقراءات, المشتركون, الإدارة
/// Renders NavigationBar on phones (`< 600dp`) and NavigationRail on office tablets (`>= 600dp`).
final class AppShell extends ConsumerStatefulWidget {
  const AppShell({
    super.key,
    required this.user,
    this.syncStatus = SyncBannerStatus.synced,
    this.pendingSyncCount = 0,
    this.onSyncNow,
  });

  final AuthSessionUser user;
  final SyncBannerStatus syncStatus;
  final int pendingSyncCount;
  final VoidCallback? onSyncNow;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

final class _AppShellState extends ConsumerState<AppShell> {
  int _selectedIndex = 0;

  static const List<_ShellTab> _employeeTabs = <_ShellTab>[
    _ShellTab(
      label: 'التحصيل السريع',
      icon: Icons.payments_outlined,
      selectedIcon: Icons.payments,
      description: 'البحث الفوري عن المشتركين وتحصيل السندات النقدية وطباعتها حرارياً.',
    ),
    _ShellTab(
      label: 'النزول الميداني',
      icon: Icons.electric_meter_outlined,
      selectedIcon: Icons.electric_meter,
      description: 'قراءة العدادات حسب مسار الحارة وحساب الفواتير محلياً بدون إنترنت.',
    ),
    _ShellTab(
      label: 'عهدتي والمزامنة',
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet,
      description: 'ملخص العهدة النقدية الشخصية وسجل السندات وحالة المزامنة.',
    ),
  ];

  static const List<_ShellTab> _adminTabs = <_ShellTab>[
    _ShellTab(
      label: 'لوحة المتابعة',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard,
      description: 'متابعة عهد الموظفين الحية، طلبات الإلغاء، وكشف الفصل التلقائي.',
    ),
    _ShellTab(
      label: 'التحصيل والقراءات',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long,
      description: 'التحصيل المكتبي وتسجيل القراءات والرسوم الإضافية.',
    ),
    _ShellTab(
      label: 'المشتركون',
      icon: Icons.people_outline,
      selectedIcon: Icons.people,
      description: 'إدارة بيانات المشتركين، كشوفات الحساب، وخطط الاشتراك.',
    ),
    _ShellTab(
      label: 'الإدارة',
      icon: Icons.admin_panel_settings_outlined,
      selectedIcon: Icons.admin_panel_settings,
      description: 'إدارة الموظفين، التسعيرة الأسبوعية، دورات الفوترة، وإعدادات المحطة.',
    ),
  ];

  List<_ShellTab> get _tabs =>
      widget.user.role == UserRole.admin ? _adminTabs : _employeeTabs;

  @override
  Widget build(BuildContext context) {
    final List<_ShellTab> tabs = _tabs;
    final int safeIndex = _selectedIndex >= tabs.length ? 0 : _selectedIndex;
    final _ShellTab currentTab = tabs[safeIndex];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isTablet = constraints.maxWidth >= 600;

        final Widget bodyContent = Column(
          children: <Widget>[
            SyncStatusBanner(
              status: widget.syncStatus,
              pendingCount: widget.pendingSyncCount,
              onSyncNow: widget.onSyncNow ?? () {},
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: SectionCard(
                      title: currentTab.label,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(currentTab.description, style: AppTypography.body),
                          const SizedBox(height: 12),
                          Text(
                            'المستخدم الحالي: ${widget.user.fullName} (${widget.user.role == UserRole.admin ? 'مدير المحطة' : 'موظف تحصيل'})',
                            style: AppTypography.bodySecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
