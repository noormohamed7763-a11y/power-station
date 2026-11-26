import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/extensions/currency_extensions.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/adaptive_master_detail_layout.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/previous_phone_match_badge.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../core/widgets/section_card.dart';
import '../../../database/app_database.dart';
import '../../field_reading/presentation/meter_replacement_dialog.dart';
import '../../subscriber_import/presentation/subscriber_import_screen.dart';
import '../data/subscribers_repository.dart';
import 'add_subscriber_screen.dart';
import 'subscribers_controller.dart';
import 'update_subscriber_phone_dialog.dart';

enum _SubscriberCardAction { updatePhone, replaceMeter, addExtraFee }

final class SubscribersScreen extends ConsumerStatefulWidget {
  const SubscribersScreen({
    super.key,
    required this.isAdmin,
    this.onCollectForSubscriber,
  });

  final bool isAdmin;
  final ValueChanged<int>? onCollectForSubscriber;

  @override
  ConsumerState<SubscribersScreen> createState() => _SubscribersScreenState();
}

final class _SubscribersScreenState extends ConsumerState<SubscribersScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedProfileTab = 0;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(subscribersControllerProvider.notifier).search(''));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddSubscriberScreen() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const AddSubscriberScreen(),
      ),
    );
  }

  Future<void> _openAddExtraFeeDialog(LocalSubscriber subscriber) async {
    final TextEditingController amountCtrl = TextEditingController();
    final TextEditingController descCtrl = TextEditingController(text: 'رسوم إعادة توصيل');
    String? localError;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, void Function(void Function()) setDialogState) =>
            AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text('إضافة رسوم إضافية — ${subscriber.fullName}',
              style: AppTypography.sectionTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('المبلغ بالريال اليمني (بدون تقريب)', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: 'مثال: 2500'),
              ),
              const SizedBox(height: 10),
              const Text('البيان / وصف الرسوم', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(hintText: 'رسوم إعادة توصيل / صيانة كابل'),
              ),
              if (localError != null) ...<Widget>[
                const SizedBox(height: 8),
                Text(localError!, style: AppTypography.caption.copyWith(color: AppColors.danger)),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () async {
                final int amount = int.tryParse(amountCtrl.text.normalizeDigits().trim()) ?? 0;
                final String desc = descCtrl.text.trim();
                if (amount <= 0 || desc.isEmpty) {
                  setDialogState(
                    () => localError = 'يرجى إدخال مبلغ أكبر من صفر ووصف واضح للرسوم.',
                  );
                  return;
                }
                Navigator.of(dialogContext).pop();
                await ref.read(subscribersControllerProvider.notifier).addExtraFee(
                      subscriberId: subscriber.id,
                      amount: amount,
                      description: desc,
                    );
              },
              child: const Text('قيد الرسوم'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openUpdatePhoneDialog(
    LocalSubscriber subscriber,
    List<PhoneHistoryEntryModel> history,
  ) async {
    await UpdateSubscriberPhoneDialog.show(
      context,
      subscriber: subscriber,
      phoneHistory: history,
    );
  }

  Future<void> _openMeterReplacementDialog(LocalSubscriber subscriber) async {
    final LocalSubscriber? updated = await MeterReplacementDialog.show(
      context,
      subscriber: subscriber,
    );
    if (updated != null && mounted) {
      await ref.read(subscribersControllerProvider.notifier).refreshSelectedSubscriber(
            updated.id,
            statusMessage:
                'تم تحديث العداد محلياً بنجاح (العداد: ${updated.meterNumber} • القراءة: ${updated.lastMeterReading.toStringAsFixed(2)}).',
          );
    }
  }

  Future<void> _handleCardAction(
    _SubscriberCardAction action,
    LocalSubscriber subscriber,
    List<PhoneHistoryEntryModel> history,
  ) async {
    switch (action) {
      case _SubscriberCardAction.updatePhone:
        await _openUpdatePhoneDialog(subscriber, history);
      case _SubscriberCardAction.replaceMeter:
        await _openMeterReplacementDialog(subscriber);
      case _SubscriberCardAction.addExtraFee:
        await _openAddExtraFeeDialog(subscriber);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SubscribersState state = ref.watch(subscribersControllerProvider);
    final List<LocalSubscriber> filtered = state.filteredSubscribers;

    final Widget masterPane = Column(
      children: <Widget>[
        // Institutional Top Action Strip: [+ إضافة مشترك جديد] + [استيراد Excel]
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onPressed: _openAddSubscriberScreen,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('إضافة مشترك جديد'),
                ),
              ),
              if (widget.isAdmin) ...<Widget>[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      backgroundColor: AppColors.surface,
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SubscriberImportScreen(standaloneScaffold: true),
                      ),
                    ),
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: const Text('استيراد Excel'),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (String v) =>
                ref.read(subscribersControllerProvider.notifier).search(v),
            decoration: const InputDecoration(
              hintText: 'بحث بالاسم أو الهاتف أو رقم العداد...',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
        ),

        // Filter Chips
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: SubscriberFilter.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (BuildContext context, int index) {
              final SubscriberFilter f = SubscriberFilter.values[index];
              final bool selected = state.filter == f;
              return ChoiceChip(
                label: Text(f.label),
                selected: selected,
                selectedColor: AppColors.primaryNavy,
                labelStyle: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.surface : AppColors.textPrimary,
                ),
                onSelected: (_) =>
                    ref.read(subscribersControllerProvider.notifier).setFilter(f),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),

        // Subscriber Cards List
        Expanded(
          child: state.isLoadingList
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : filtered.isEmpty
                  ? const Center(
                      child: Text('لا يوجد مشتركون مطابقون.', style: AppTypography.bodySecondary),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int index) {
                        final LocalSubscriber sub = filtered[index];
                        final bool isSelected = state.selectedSubscriber?.id == sub.id;
                        return InkWell(
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                          onTap: () {
                            setState(() => _selectedProfileTab = 0);
                            ref.read(subscribersControllerProvider.notifier).selectSubscriber(sub);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryNavy.withValues(alpha: 0.04)
                                  : AppColors.surface,
                              borderRadius: const BorderRadius.all(Radius.circular(10)),
                              border: Border.all(
                                color: isSelected ? AppColors.primaryNavy : AppColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(sub.fullName, style: AppTypography.sectionTitle),
                                          const SizedBox(height: 3),
                                          Text(
                                            'عداد: ${sub.meterNumber}  •  ${sub.phone}',
                                            style: AppTypography.numericSmall,
                                          ),
                                          if (state.matchedByPreviousPhoneIds.contains(sub.id))
                                            PreviousPhoneMatchBadge(currentPhone: sub.phone),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    RialAmountText(
                                      amount: sub.cachedBalance,
                                      style: AppTypography.amountMedium,
                                      showCreditSuffix: true,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 38),
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                        ),
                                        onPressed: () {
                                          setState(() => _selectedProfileTab = 0);
                                          ref
                                              .read(subscribersControllerProvider.notifier)
                                              .selectSubscriber(sub);
                                        },
                                        child: const Text('معاينة'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          minimumSize: const Size(0, 38),
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                        ),
                                        onPressed: widget.onCollectForSubscriber != null
                                            ? () => widget.onCollectForSubscriber!(sub.id)
                                            : () {
                                                setState(() => _selectedProfileTab = 0);
                                                ref
                                                    .read(subscribersControllerProvider.notifier)
                                                    .selectSubscriber(sub);
                                              },
                                        child: const Text('سداد'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    PopupMenuButton<_SubscriberCardAction>(
                                      tooltip: 'إجراءات',
                                      onSelected: (_SubscriberCardAction action) =>
                                          _handleCardAction(action, sub, state.phoneHistory),
                                      itemBuilder: (BuildContext context) =>
                                          <PopupMenuEntry<_SubscriberCardAction>>[
                                        const PopupMenuItem<_SubscriberCardAction>(
                                          value: _SubscriberCardAction.updatePhone,
                                          child: Text('تحديث الهاتف'),
                                        ),
                                        const PopupMenuItem<_SubscriberCardAction>(
                                          value: _SubscriberCardAction.replaceMeter,
                                          child: Text('تبديل / تصفير العداد'),
                                        ),
                                        if (widget.isAdmin)
                                          const PopupMenuItem<_SubscriberCardAction>(
                                            value: _SubscriberCardAction.addExtraFee,
                                            child: Text('إضافة رسوم إضافية'),
                                          ),
                                      ],
                                      child: Container(
                                        height: 38,
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        decoration: BoxDecoration(
                                          color: AppColors.canvas,
                                          borderRadius: const BorderRadius.all(Radius.circular(8)),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            Text('إجراءات', style: AppTypography.bodySecondary),
                                            SizedBox(width: 2),
                                            Icon(Icons.more_vert, size: 16),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );

    final Widget ledgerPane = _buildLedgerDetailPane(state);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isPhone = constraints.maxWidth < 600;
        if (isPhone && state.selectedSubscriber != null) {
          return Column(
            children: <Widget>[
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: <Widget>[
                    TextButton.icon(
                      onPressed: () =>
                          ref.read(subscribersControllerProvider.notifier).clearSelection(),
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('العودة لقائمة المشتركين'),
                    ),
                    const Spacer(),
                    const Text('ملف المشترك وكشف الحساب', style: AppTypography.caption),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: ledgerPane),
            ],
          );
        }

        return AdaptiveMasterDetailLayout(master: masterPane, detail: ledgerPane);
      },
    );
  }

  Widget _buildLedgerDetailPane(SubscribersState state) {
    final LocalSubscriber? sub = state.selectedSubscriber;
    if (sub == null) {
      return const Center(
        child: Text(
          'اختر مشتركاً لعرض ملف المشترك وكشف الحساب المالي الكامل.',
          style: AppTypography.bodySecondary,
        ),
      );
    }

    final ServiceStatus serviceStatus = ServiceStatus.fromCode(sub.serviceStatus);
    final (String statusLabel, Color statusFg, Color statusBg) = switch (serviceStatus) {
      ServiceStatus.active => ('نشط', AppColors.success, AppColors.successTint),
      ServiceStatus.disconnected => ('مفصول', AppColors.danger, AppColors.dangerTint),
      ServiceStatus.suspended => ('موقوف', AppColors.warning, AppColors.warningTint),
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (state.statusMessage != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.successTint,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: AppColors.success),
              ),
              child: Text(
                state.statusMessage!,
                style: AppTypography.bodySecondary.copyWith(color: AppColors.success),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (state.errorMessage != null) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerTint,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: AppColors.danger),
              ),
              child: Text(
                state.errorMessage!,
                style: AppTypography.bodySecondary.copyWith(color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Profile Summary Card (Matches Mockup 4)
          SectionCard(
            title: sub.fullName,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: const BorderRadius.all(Radius.circular(6)),
                border: Border.all(color: statusFg.withValues(alpha: 0.45)),
              ),
              child: Text(
                statusLabel,
                style: AppTypography.caption.copyWith(
                  color: statusFg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'عداد: ${sub.meterNumber}  •  ${sub.phone}',
                  style: AppTypography.numericSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${sub.zoneName.isNotEmpty ? '${sub.zoneName}  •  ' : ''}آخر قراءة: ${sub.lastMeterReading.toStringAsFixed(2)}',
                  style: AppTypography.caption,
                ),
                if (sub.previousPhone != null && sub.previousPhone!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text('الرقم السابق: ${sub.previousPhone}', style: AppTypography.caption),
                ],
                const Divider(height: 20),
                Row(
                  children: <Widget>[
                    const Expanded(
                      child: Text('الرصيد المستحق', style: AppTypography.fieldLabel),
                    ),
                    RialAmountText(
                      amount: sub.cachedBalance,
                      style: AppTypography.amountLarge,
                      showCreditSuffix: true,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    if (widget.onCollectForSubscriber != null) ...<Widget>[
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                          onPressed: state.isSubmitting
                              ? null
                              : () => widget.onCollectForSubscriber!(sub.id),
                          child: const Text('سداد'),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (widget.isAdmin) ...<Widget>[
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                          onPressed: state.isSubmitting
                              ? null
                              : () => _openAddExtraFeeDialog(sub),
                          child: const Text('إضافة رسوم إضافية'),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                        onPressed: state.isSubmitting
                            ? null
                            : () => _openUpdatePhoneDialog(sub, state.phoneHistory),
                        child: const Text('تحديث الهاتف'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 40)),
                  onPressed:
                      state.isSubmitting ? null : () => _openMeterReplacementDialog(sub),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: const Text('تبديل / تصفير العداد'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3-Tab Institutional History Card: كشف الحساب | سجل الهاتف | سجل العداد
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _profileTabButton(0, 'كشف الحساب', sub),
                    _profileTabButton(1, 'سجل الهاتف', sub),
                    _profileTabButton(2, 'سجل العداد', sub),
                  ],
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: switch (_selectedProfileTab) {
                    0 => _buildLedgerTab(state),
                    1 => _buildPhoneHistoryTab(sub, state),
                    _ => _buildMeterTab(sub, state),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileTabButton(int index, String label, LocalSubscriber sub) {
    final bool selected = _selectedProfileTab == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => _selectedProfileTab = index);
          if (index == 1) {
            ref.read(subscribersControllerProvider.notifier).loadPhoneHistory(sub.id);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.primaryNavy : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.fieldLabel.copyWith(
              color: selected ? AppColors.primaryNavy : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLedgerTab(SubscribersState state) {
    if (state.isLoadingLedger) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    if (state.ledgerEntries.isEmpty) {
      return const Text('لا توجد قيود مالية مسجلة.', style: AppTypography.bodySecondary);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Crisp 4-column Institutional Header Strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
          child: const Row(
            children: <Widget>[
              Expanded(flex: 3, child: Text('البيان', style: AppTypography.caption)),
              Expanded(
                flex: 2,
                child: Text('المبلغ', textAlign: TextAlign.end, style: AppTypography.caption),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.ledgerEntries.length,
          separatorBuilder: (_, _) => const Divider(height: 16),
          itemBuilder: (BuildContext context, int index) {
            final LedgerEntryModel entry = state.ledgerEntries[index];
            final String dateStr = entry.createdAtUtc.toLocal().toString().substring(0, 16);
            final String amountLabel = entry.isDebit
                ? '+${entry.amount.toYemeniRial()}'
                : entry.amount.toYemeniRial();
            final Color amountColor = entry.isDebit ? AppColors.danger : AppColors.success;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        entry.entryType.arabicLabel,
                        style: AppTypography.fieldLabel,
                      ),
                    ),
                    Text(
                      amountLabel,
                      style: AppTypography.amountMedium.copyWith(color: amountColor),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(entry.description, style: AppTypography.bodySecondary),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Expanded(child: Text(dateStr, style: AppTypography.caption)),
                    Text(
                      'الرصيد بعد القيد: ${entry.balanceAfter.toYemeniRial()}',
                      style: AppTypography.numericSmall,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPhoneHistoryTab(LocalSubscriber sub, SubscribersState state) {
    if (state.phoneHistory.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('الهاتف الحالي: ${sub.phone}', style: AppTypography.numericSmall),
          if (sub.previousPhone != null && sub.previousPhone!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text('الهاتف السابق المسجل محلياً: ${sub.previousPhone}',
                style: AppTypography.bodySecondary),
          ] else ...<Widget>[
            const SizedBox(height: 6),
            const Text('لا توجد تغييرات سابقة لرقم الهاتف.', style: AppTypography.bodySecondary),
          ],
        ],
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: state.phoneHistory.length,
      separatorBuilder: (_, _) => const Divider(height: 14),
      itemBuilder: (BuildContext context, int index) {
        final PhoneHistoryEntryModel item = state.phoneHistory[index];
        final String dateStr = item.changedAtUtc.toLocal().toString().substring(0, 16);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('${item.oldPhone}  ←  ${item.newPhone}', style: AppTypography.numericSmall),
            const SizedBox(height: 2),
            Text('السبب: ${item.reason}', style: AppTypography.bodySecondary),
            Text(dateStr, style: AppTypography.caption),
          ],
        );
      },
    );
  }

  Widget _buildMeterTab(LocalSubscriber sub, SubscribersState state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(child: Text('رقم العداد الحالي', style: AppTypography.bodySecondary)),
              Text(sub.meterNumber, style: AppTypography.numericSmall),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Expanded(child: Text('آخر قراءة مسجلة', style: AppTypography.bodySecondary)),
              Text(sub.lastMeterReading.toStringAsFixed(2), style: AppTypography.numericSmall),
            ],
          ),
          const SizedBox(height: 12),
          FieldActionButton(
            label: 'تسجيل تبديل عداد / تصفير (9999 -> 0000)',
            variant: FieldButtonVariant.secondary,
            onPressed: state.isSubmitting ? null : () => _openMeterReplacementDialog(sub),
          ),
        ],
      );
}
