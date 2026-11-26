import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/extensions/currency_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../core/widgets/section_card.dart';
import '../../admin_sms/presentation/admin_sms_screen.dart';
import '../domain/admin_dashboard_models.dart';
import 'admin_dashboard_controller.dart';

final class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({
    super.key,
    this.onOpenSubscriberLedger,
    this.onOpenSmsManagement,
  });

  final ValueChanged<int>? onOpenSubscriberLedger;
  final VoidCallback? onOpenSmsManagement;

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

final class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  String? _feedbackBanner;
  bool _feedbackIsError = false;
  int _selectedAlertsTab = 0;

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _feedbackBanner = message;
      _feedbackIsError = isError;
    });
  }

  Future<void> _confirmSettleCustody(EmployeeCustodySummary employee) async {
    final TextEditingController notesController = TextEditingController();

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('تأكيد تصفية العهدة النقدية', style: AppTypography.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('الموظف: ${employee.fullName}', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            Text(
              'المبلغ المطلوب استلامه: ${employee.unsettledCustodyAmount.toYemeniRial()}',
              style: AppTypography.amountMedium,
            ),
            Text(
              'عدد السندات النشطة: ${employee.unsettledReceiptsCount}',
              style: AppTypography.numericSmall,
            ),
            const SizedBox(height: 12),
            const Text('ملاحظات التصفية (اختياري)', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(hintText: 'مثال: استلام نقدي نهاية اليوم'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('اعتماد وتصفية العهدة'),
          ),
        ],
      ),
    );

    final String notes = notesController.text.trim();

    if (confirmed != true) {
      return;
    }

    final AppResult<SettlementReceiptSummary> result =
        await ref.read(adminDashboardControllerProvider.notifier).settleCustody(
              employeeUserId: employee.employeeUserId,
              notes: notes.isEmpty ? null : notes,
            );

    switch (result) {
      case AppSuccess<SettlementReceiptSummary>(:final SettlementReceiptSummary data):
        _showFeedback(
          'تمت تصفية عهدة ${employee.fullName} بمبلغ ${data.totalCollectedAmount.toYemeniRial()} بنجاح.',
        );
      case AppFailure<SettlementReceiptSummary>(:final String message):
        _showFeedback(message, isError: true);
    }
  }

  Future<void> _confirmApproveCancellation(PendingCancellationItem item) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('اعتماد إلغاء سند (${item.localReceiptCode})',
            style: AppTypography.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerTint,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
              ),
              child: const Text(
                'سيتم عكس القيد وإعادة المبلغ إلى مديونية المشترك وإسقاطه من عهدة الموظف.',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('المبلغ: ${item.amountPaid.toYemeniRial()}', style: AppTypography.amountMedium),
            if (item.cancellationReason != null && item.cancellationReason!.isNotEmpty)
              Text('سبب الطلب: ${item.cancellationReason}', style: AppTypography.bodySecondary),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('تأكيد اعتماد الإلغاء'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final AppResult<void> result = await ref
        .read(adminDashboardControllerProvider.notifier)
        .approveCancellation(item.paymentId);

    switch (result) {
      case AppSuccess<void>():
        _showFeedback('تم اعتماد إلغاء السند ${item.localReceiptCode} وعكس القيد المالي بنجاح.');
      case AppFailure<void>(:final String message):
        _showFeedback(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AdminDashboardSnapshot> asyncDashboard =
        ref.watch(adminDashboardControllerProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardControllerProvider.notifier).refresh(),
      child: asyncDashboard.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (Object error, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            SectionCard(
              title: 'تعذر تحميل لوحة المتابعة',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    error.toString().replaceFirst('Bad state: ', ''),
                    style: AppTypography.bodySecondary.copyWith(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                  FieldActionButton(
                    label: 'إعادة المحاولة',
                    variant: FieldButtonVariant.secondary,
                    onPressed: () =>
                        ref.read(adminDashboardControllerProvider.notifier).refresh(),
                  ),
                ],
              ),
            ),
          ],
        ),
        data: (AdminDashboardSnapshot dashboard) => LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isTablet = constraints.maxWidth >= 700;

            final Widget custodyCard = _buildEmployeeCustodySection(dashboard);
            final Widget pendingCard = _buildPendingCancellationsSection(dashboard);
            final Widget disconnectionCard = _buildDisconnectionListSection(dashboard);
            final Widget fieldAlertsCard = _buildFieldAlertsSection(dashboard.fieldAlerts);

            return ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (_feedbackBanner != null) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _feedbackIsError ? AppColors.dangerTint : AppColors.successTint,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(
                        color: _feedbackIsError ? AppColors.danger : AppColors.success,
                      ),
                    ),
                    child: Text(
                      _feedbackBanner!,
                      style: AppTypography.bodySecondary.copyWith(
                        color: _feedbackIsError ? AppColors.danger : AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (dashboard.license != null &&
                    (dashboard.license!.shouldShowWarningBanner ||
                        dashboard.license!.shouldShowCriticalBanner)) ...<Widget>[
                  _buildLicenseStatusBanner(dashboard.license!),
                  const SizedBox(height: 12),
                ],
                if (dashboard.smsStatus.isGatewayPaused) ...<Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerTint,
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                      border: Border.all(color: AppColors.danger, width: 1),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            dashboard.smsStatus.alertMessageArabic ??
                                'توقفت بوابة الرسائل بعد 5 محاولات فاشلة متتالية — تحقق من رصيد الباقة أو الشبكة',
                            style: AppTypography.bodySecondary.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          onPressed: () {
                            if (widget.onOpenSmsManagement != null) {
                              widget.onOpenSmsManagement!();
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const AdminSmsScreen(standaloneScaffold: true),
                                ),
                              );
                            }
                          },
                          child: const Text('فتح إدارة SMS'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildExecutiveSummaryStrip(dashboard),
                const SizedBox(height: 14),
                if (isTablet)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: custodyCard),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          children: <Widget>[
                            pendingCard,
                            const SizedBox(height: 14),
                            disconnectionCard,
                          ],
                        ),
                      ),
                    ],
                  )
                else ...<Widget>[
                  custodyCard,
                  const SizedBox(height: 14),
                  pendingCard,
                  const SizedBox(height: 14),
                  disconnectionCard,
                ],
                const SizedBox(height: 14),
                fieldAlertsCard,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildLicenseStatusBanner(LicenseSummary license) {
    final bool isCritical = license.shouldShowCriticalBanner;
    final Color fg = isCritical ? AppColors.danger : AppColors.warning;
    final Color bg = isCritical ? AppColors.dangerTint : AppColors.warningTint;

    final String title = switch (license.status) {
      LicenseStatus.suspended => 'الترخيص معلق مؤقتاً',
      LicenseStatus.expired => 'انتهت صلاحية الترخيص وفترة السماح',
      LicenseStatus.gracePeriod => 'فترة السماح — متبقي ${license.daysRemaining} يوم',
      LicenseStatus.active => 'تنبيه قرب انتهاء الترخيص — متبقي ${license.daysRemaining} يوم',
    };

    final String body = license.arabicNotice ??
        (isCritical
            ? 'تم إيقاف القراءات والدورات الجديدة مؤقتاً، بينما تبقى مزامنة سندات القبض المعلقة وتصفية العُهد وكشوفات الحسابات متاحة بالكامل.'
            : 'يرجى التواصل مع إدارة المنصة لتجديد الاشتراك قبل انتهاء المهلة.');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        border: Border.all(color: fg, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                isCritical ? Icons.gpp_bad_outlined : Icons.schedule_outlined,
                color: fg,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.sectionTitle.copyWith(
                    color: fg,
                    fontFeatures: AppTypography.tabularFeatures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: AppTypography.bodySecondary.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
              fontFeatures: AppTypography.tabularFeatures,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutiveSummaryStrip(AdminDashboardSnapshot dashboard) {
    return Row(
      children: <Widget>[
        Expanded(
          child: SectionCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('إجمالي العُهد المعلقة', style: AppTypography.caption),
                const SizedBox(height: 4),
                RialAmountText(
                  amount: dashboard.totalUnsettledCustodyAmount,
                  style: AppTypography.amountMedium,
                  useSemanticColor: false,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SectionCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('طلبات الإلغاء', style: AppTypography.caption),
                const SizedBox(height: 4),
                Text(
                  '${dashboard.pendingCancellations.length}',
                  style: AppTypography.amountMedium.copyWith(
                    color: dashboard.pendingCancellations.isEmpty
                        ? AppColors.primaryNavy
                        : AppColors.warning,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SectionCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('مستحقو الفصل', style: AppTypography.caption),
                const SizedBox(height: 4),
                Text(
                  '${dashboard.disconnectionList.length}',
                  style: AppTypography.amountMedium.copyWith(
                    color: dashboard.disconnectionList.isEmpty
                        ? AppColors.primaryNavy
                        : AppColors.danger,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmployeeCustodySection(AdminDashboardSnapshot dashboard) {
    return SectionCard(
      title: 'عُهد الموظفين والمزامنة',
      child: dashboard.employeeCustodies.isEmpty
          ? const Text('لا يوجد موظفون مسجلون حالياً.', style: AppTypography.bodySecondary)
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: dashboard.employeeCustodies.length,
              separatorBuilder: (_, _) => const Divider(height: 20),
              itemBuilder: (BuildContext context, int index) {
                final EmployeeCustodySummary emp = dashboard.employeeCustodies[index];
                final (String syncLabel, Color syncFg, Color syncBg) = _syncBadge(emp);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(emp.fullName, style: AppTypography.fieldLabel),
                              Text(emp.phone, style: AppTypography.numericSmall),
                            ],
                          ),
                        ),
                        _badge(syncLabel, syncFg, syncBg),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'السندات: ${emp.unsettledReceiptsCount}  •  معلق إلغاء: ${emp.pendingCancellationsCount}',
                            style: AppTypography.numericSmall,
                          ),
                        ),
                        RialAmountText(
                          amount: emp.unsettledCustodyAmount,
                          useSemanticColor: false,
                        ),
                      ],
                    ),
                    if (emp.unsettledCustodyAmount > 0) ...<Widget>[
                      const SizedBox(height: 10),
                      FieldActionButton(
                        label: 'تصفية العهدة',
                        variant: FieldButtonVariant.secondary,
                        onPressed: () => _confirmSettleCustody(emp),
                      ),
                    ],
                  ],
                );
              },
            ),
    );
  }

  Widget _buildPendingCancellationsSection(AdminDashboardSnapshot dashboard) {
    return SectionCard(
      title: 'طلبات إلغاء السندات المعلقة',
      child: dashboard.pendingCancellations.isEmpty
          ? const Text('لا توجد طلبات إلغاء معلقة.', style: AppTypography.bodySecondary)
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: dashboard.pendingCancellations.length,
              separatorBuilder: (_, _) => const Divider(height: 20),
              itemBuilder: (BuildContext context, int index) {
                final PendingCancellationItem item = dashboard.pendingCancellations[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'سند: ${item.localReceiptCode}',
                            style: AppTypography.fieldLabel,
                          ),
                        ),
                        RialAmountText(amount: item.amountPaid, useSemanticColor: false),
                      ],
                    ),
                    if (item.cancellationReason != null &&
                        item.cancellationReason!.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'السبب: ${item.cancellationReason}',
                        style: AppTypography.bodySecondary,
                      ),
                    ],
                    const SizedBox(height: 10),
                    FieldActionButton(
                      label: 'اعتماد الإلغاء',
                      variant: FieldButtonVariant.danger,
                      onPressed: () => _confirmApproveCancellation(item),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildDisconnectionListSection(AdminDashboardSnapshot dashboard) {
    return SectionCard(
      title: 'كشف الفصل المستحق',
      child: dashboard.disconnectionList.isEmpty
          ? const Text('لا يوجد مشتركون مستحقون للفصل حالياً.', style: AppTypography.bodySecondary)
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: dashboard.disconnectionList.length,
              separatorBuilder: (_, _) => const Divider(height: 16),
              itemBuilder: (BuildContext context, int index) {
                final DisconnectionCandidateItem item = dashboard.disconnectionList[index];
                return InkWell(
                  onTap: widget.onOpenSubscriberLedger == null
                      ? null
                      : () => widget.onOpenSubscriberLedger!(item.subscriberId),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(item.fullName, style: AppTypography.fieldLabel),
                          ),
                          RialAmountText(amount: item.cachedBalance),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'عداد: ${item.meterNumber}  •  تأخير: ${item.unpaidOverdueWeeks} أسابيع',
                              style: AppTypography.numericSmall,
                            ),
                          ),
                          _badge(
                            item.triggerBadgeLabel,
                            AppColors.danger,
                            AppColors.dangerTint,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildFieldAlertsSection(FieldAlertsSnapshot alerts) {
    final List<(int, String)> tabs = <(int, String)>[
      (0, 'قراءات شاذة ومكررة (${alerts.consumptionAnomalies.length})'),
      (1, 'تغييرات أرقام الهواتف (${alerts.phoneChanges.length})'),
      (2, 'عمليات تبديل وتصفير العدادات (${alerts.meterReplacements.length})'),
    ];

    return SectionCard(
      title: 'تنبيهات الميدان والرقابة',
      trailing: _badge(
        '${alerts.totalCount}',
        alerts.totalCount == 0 ? AppColors.primaryNavy : AppColors.warning,
        alerts.totalCount == 0 ? AppColors.canvas : AppColors.warningTint,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: tabs.map(((int, String) tab) {
              final bool selected = _selectedAlertsTab == tab.$1;
              return ChoiceChip(
                label: Text(tab.$2),
                selected: selected,
                selectedColor: AppColors.primaryNavy,
                labelStyle: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.surface : AppColors.textPrimary,
                ),
                onSelected: (_) => setState(() => _selectedAlertsTab = tab.$1),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 14),
          switch (_selectedAlertsTab) {
            0 => _buildAnomaliesList(alerts.consumptionAnomalies),
            1 => _buildPhoneChangesList(alerts.phoneChanges),
            _ => _buildMeterReplacementsList(alerts.meterReplacements),
          },
        ],
      ),
    );
  }

  Widget _buildAnomaliesList(List<ReadingAnomalyAlertItem> items) {
    if (items.isEmpty) {
      return const Text('لا توجد قراءات شاذة أو مكررة مسجلة.',
          style: AppTypography.bodySecondary);
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 16),
      itemBuilder: (BuildContext context, int index) {
        final ReadingAnomalyAlertItem item = items[index];
        final (Color fg, Color bg) = item.anomalyType == ReadingAnomalyType.duplicateCycleReading
            ? (AppColors.danger, AppColors.dangerTint)
            : (AppColors.warning, AppColors.warningTint);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${item.subscriberName} (${item.meterNumber})',
                    style: AppTypography.fieldLabel,
                  ),
                ),
                _badge(item.anomalyType.arabicLabel, fg, bg),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'القراءة: ${item.previousReading.toStringAsFixed(2)} -> ${item.currentReading.toStringAsFixed(2)}  •  الاستهلاك: ${item.consumption.toStringAsFixed(2)} ك.و',
              style: AppTypography.numericSmall,
            ),
            if (item.anomalyNotes != null && item.anomalyNotes!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(item.anomalyNotes!, style: AppTypography.bodySecondary),
            ],
            const SizedBox(height: 4),
            Text('المحصل: ${item.employeeName}', style: AppTypography.caption),
          ],
        );
      },
    );
  }

  Widget _buildPhoneChangesList(List<PhoneChangeAlertItem> items) {
    if (items.isEmpty) {
      return const Text('لا توجد تغييرات حديثة على أرقام الهواتف.',
          style: AppTypography.bodySecondary);
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 16),
      itemBuilder: (BuildContext context, int index) {
        final PhoneChangeAlertItem item = items[index];
        final String timeLabel = item.changedAtUtc.toLocal().toString().substring(0, 16);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${item.subscriberName} (${item.meterNumber})',
                    style: AppTypography.fieldLabel,
                  ),
                ),
                Text(timeLabel, style: AppTypography.caption),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'من ${item.oldPhone} إلى ${item.newPhone}',
              style: AppTypography.numericSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'السبب: ${item.reason}  •  بواسطة: ${item.employeeName}',
              style: AppTypography.bodySecondary,
            ),
          ],
        );
      },
    );
  }

  Widget _buildMeterReplacementsList(List<MeterReplacementAlertItem> items) {
    if (items.isEmpty) {
      return const Text('لا توجد عمليات تبديل أو تصفير عدادات مسجلة.',
          style: AppTypography.bodySecondary);
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 16),
      itemBuilder: (BuildContext context, int index) {
        final MeterReplacementAlertItem item = items[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(item.subscriberName, style: AppTypography.fieldLabel),
                ),
                _badge(
                  item.replacementType.arabicLabel,
                  AppColors.primaryNavy,
                  AppColors.canvas,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'العداد: ${item.oldMeterNumber} -> ${item.newMeterNumber}  •  القراءة: ${item.oldMeterFinalReading.toStringAsFixed(2)} -> ${item.newMeterInitialReading.toStringAsFixed(2)}',
              style: AppTypography.numericSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'السبب: ${item.reason}  •  بواسطة: ${item.employeeName}',
              style: AppTypography.bodySecondary,
            ),
          ],
        );
      },
    );
  }

  (String, Color, Color) _syncBadge(EmployeeCustodySummary emp) {
    if (!emp.isActive) {
      return ('موقوف', AppColors.danger, AppColors.dangerTint);
    }
    if (emp.lastSyncAtUtc == null) {
      return ('لم يزامن بعد', AppColors.warning, AppColors.warningTint);
    }
    final Duration age = DateTime.now().toUtc().difference(emp.lastSyncAtUtc!);
    if (age.inHours >= 6) {
      return ('تأخر مزامنة (${age.inHours} س)', AppColors.warning, AppColors.warningTint);
    }
    return ('متزامن', AppColors.success, AppColors.successTint);
  }

  Widget _badge(String text, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          border: Border.all(color: fg.withValues(alpha: 0.4)),
        ),
        child: Text(
          text,
          style: AppTypography.caption.copyWith(color: fg, fontWeight: FontWeight.w700),
        ),
      );
}
