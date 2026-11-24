import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/currency_extensions.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/adaptive_master_detail_layout.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/previous_phone_match_badge.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/yemeni_phone_field.dart';
import '../../../database/app_database.dart';
import '../../field_reading/presentation/meter_replacement_dialog.dart';
import '../../subscriber_import/presentation/subscriber_import_screen.dart';
import '../data/subscribers_repository.dart';
import 'subscribers_controller.dart';
import 'update_subscriber_phone_dialog.dart';

final class SubscribersScreen extends ConsumerStatefulWidget {
  const SubscribersScreen({
    super.key,
    required this.isAdmin,
  });

  final bool isAdmin;

  @override
  ConsumerState<SubscribersScreen> createState() => _SubscribersScreenState();
}

final class _SubscribersScreenState extends ConsumerState<SubscribersScreen> {
  final TextEditingController _searchController = TextEditingController();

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

  Future<void> _openCreateSubscriberDialog() async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController phoneCtrl = TextEditingController();
    final TextEditingController meterCtrl = TextEditingController();
    final TextEditingController readingCtrl = TextEditingController(text: '0');
    final TextEditingController openingCtrl = TextEditingController(text: '0');

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('إضافة مشترك جديد', style: AppTypography.sectionTitle),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text('اسم المشترك الكامل', style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nameCtrl,
                    validator: (String? v) =>
                        v == null || v.trim().isEmpty ? 'الاسم مطلوب.' : null,
                  ),
                  const SizedBox(height: 10),
                  YemeniPhoneField(controller: phoneCtrl, label: 'رقم هاتف المشترك'),
                  const SizedBox(height: 10),
                  const Text('رقم العداد', style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: meterCtrl,
                    validator: (String? v) =>
                        v == null || v.trim().isEmpty ? 'رقم العداد مطلوب.' : null,
                  ),
                  const SizedBox(height: 10),
                  const Text('القراءة الافتتاحية (ك.و)', style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: readingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 10),
                  const Text('الرصيد الافتتاحي (ريال يمني - اختياري)',
                      style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: openingCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) {
                return;
              }
              final double initRead =
                  double.tryParse(readingCtrl.text.normalizeDigits().trim()) ?? 0;
              final int openingBal =
                  int.tryParse(openingCtrl.text.normalizeDigits().trim()) ?? 0;

              Navigator.of(dialogContext).pop();
              await ref.read(subscribersControllerProvider.notifier).createSubscriber(
                    zoneId: 1,
                    subscriptionPlanId: 1,
                    routeSequence: 1,
                    fullName: nameCtrl.text,
                    phone: phoneCtrl.text,
                    meterNumber: meterCtrl.text,
                    initialMeterReading: initRead,
                    openingBalance: openingBal,
                  );
            },
            child: const Text('حفظ المشترك'),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    final SubscribersState state = ref.watch(subscribersControllerProvider);
    final List<LocalSubscriber> filtered = state.filteredSubscribers;

    final Widget masterPane = Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (String v) =>
                      ref.read(subscribersControllerProvider.notifier).search(v),
                  decoration: const InputDecoration(
                    hintText: 'بحث بالاسم، الهاتف، أو العداد...',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (widget.isAdmin) ...<Widget>[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriberImportScreen(standaloneScaffold: true),
                    ),
                  ),
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: const Text('استيراد Excel'),
                ),
                const SizedBox(width: 8),
              ],
              IconButton.filled(
                tooltip: 'إضافة مشترك جديد',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryNavy,
                  foregroundColor: AppColors.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                ),
                onPressed: _openCreateSubscriberDialog,
                icon: const Icon(Icons.person_add_alt_1),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 40,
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
        const SizedBox(height: 6),
        const Divider(height: 1),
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
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final LocalSubscriber sub = filtered[index];
                        final bool isSelected = state.selectedSubscriber?.id == sub.id;
                        return InkWell(
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                          onTap: () => ref
                              .read(subscribersControllerProvider.notifier)
                              .selectSubscriber(sub),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryNavy.withValues(alpha: 0.05)
                                  : AppColors.surface,
                              borderRadius: const BorderRadius.all(Radius.circular(10)),
                              border: Border.all(
                                color: isSelected ? AppColors.primaryNavy : AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(sub.fullName, style: AppTypography.fieldLabel),
                                      Text(
                                        'عداد: ${sub.meterNumber}  •  ${sub.phone}',
                                        style: AppTypography.numericSmall,
                                      ),
                                      if (state.matchedByPreviousPhoneIds.contains(sub.id))
                                        PreviousPhoneMatchBadge(currentPhone: sub.phone),
                                    ],
                                  ),
                                ),
                                RialAmountText(amount: sub.cachedBalance, showCreditSuffix: true),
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
          'اختر مشتركاً لعرض كشف الحساب المالي الكامل.',
          style: AppTypography.bodySecondary,
        ),
      );
    }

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
          SectionCard(
            title: sub.fullName,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Expanded(
                        child: Text('الرصيد الحالي:', style: AppTypography.bodySecondary)),
                    RialAmountText(
                      amount: sub.cachedBalance,
                      style: AppTypography.amountLarge,
                      showCreditSuffix: true,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'عداد: ${sub.meterNumber}  •  هاتف: ${sub.phone}  •  آخر قراءة: ${sub.lastMeterReading.toStringAsFixed(2)}',
                  style: AppTypography.numericSmall,
                ),
                if (sub.previousPhone != null && sub.previousPhone!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    'الرقم السابق: ${sub.previousPhone}',
                    style: AppTypography.caption,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: state.isSubmitting
                            ? null
                            : () => _openUpdatePhoneDialog(sub, state.phoneHistory),
                        icon: const Icon(Icons.phone_outlined, size: 18),
                        label: const Text('تحديث الهاتف'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            state.isSubmitting ? null : () => _openMeterReplacementDialog(sub),
                        icon: const Icon(Icons.swap_horiz, size: 18),
                        label: const Text('تبديل / تصفير العداد'),
                      ),
                    ),
                  ],
                ),
                if (widget.isAdmin) ...<Widget>[
                  const SizedBox(height: 10),
                  FieldActionButton(
                    label: 'إضافة رسوم إضافية',
                    variant: FieldButtonVariant.secondary,
                    icon: Icons.add_card_outlined,
                    isLoading: state.isSubmitting,
                    onPressed: () => _openAddExtraFeeDialog(sub),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: 'كشف الحساب المالي (غير قابل للتعديل)',
            child: state.isLoadingLedger
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : state.ledgerEntries.isEmpty
                    ? const Text('لا توجد قيود مالية مسجلة.', style: AppTypography.bodySecondary)
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.ledgerEntries.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (BuildContext context, int index) {
                          final LedgerEntryModel entry = state.ledgerEntries[index];
                          final String dateStr =
                              entry.createdAtUtc.toLocal().toString().substring(0, 16);
                          final String amountLabel = entry.isDebit
                              ? '+${entry.amount.toYemeniRial()}'
                              : entry.amount.toYemeniRial();
                          final Color amountColor =
                              entry.isDebit ? AppColors.danger : AppColors.success;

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
          ),
        ],
      ),
    );
  }
}
