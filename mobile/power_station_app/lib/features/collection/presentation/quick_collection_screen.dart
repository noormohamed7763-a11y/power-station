import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/currency_extensions.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/printing/receipt_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/adaptive_master_detail_layout.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/previous_phone_match_badge.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../core/widgets/section_card.dart';
import '../../../database/app_database.dart';
import 'collection_controller.dart';

final class QuickCollectionScreen extends ConsumerStatefulWidget {
  const QuickCollectionScreen({
    super.key,
    this.onSyncRequested,
  });

  final VoidCallback? onSyncRequested;

  @override
  ConsumerState<QuickCollectionScreen> createState() => _QuickCollectionScreenState();
}

final class _QuickCollectionScreenState extends ConsumerState<QuickCollectionScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() => ref.read(collectionControllerProvider.notifier).initialize());
  }

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  int _parseExactYer(String raw) {
    final String ascii = raw.normalizeDigits().replaceAll(',', '').trim();
    return int.tryParse(ascii) ?? 0;
  }

  Future<void> _handleCollect(CollectionState state) async {
    final int amount = _parseExactYer(_amountController.text);
    final ReceiptData? receipt =
        await ref.read(collectionControllerProvider.notifier).collectAndPrint(amountPaid: amount);

    if (receipt != null && mounted) {
      _amountController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final CollectionState state = ref.watch(collectionControllerProvider);

    final Widget searchPane = Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            onChanged: (String value) {
              ref.read(collectionControllerProvider.notifier).search(value);
            },
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم، رقم الهاتف، أو رقم العداد...',
              prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        ref.read(collectionControllerProvider.notifier).search('');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
              : state.results.isEmpty
                  ? const Center(
                      child: Text(
                        'لا توجد نتائج مطابقة.',
                        style: AppTypography.bodySecondary,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: state.results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (BuildContext context, int index) {
                        final LocalSubscriber sub = state.results[index];
                        final bool isSelected = state.selectedSubscriber?.id == sub.id;
                        return InkWell(
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                          onTap: () {
                            _amountController.clear();
                            ref.read(collectionControllerProvider.notifier).selectSubscriber(sub);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryNavy.withValues(alpha: 0.05)
                                  : AppColors.surface,
                              borderRadius: const BorderRadius.all(Radius.circular(10)),
                              border: Border.all(
                                color: isSelected ? AppColors.primaryNavy : AppColors.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(sub.fullName, style: AppTypography.sectionTitle),
                                      const SizedBox(height: 4),
                                      Text(
                                        'عداد: ${sub.meterNumber}  •  ${sub.phone}',
                                        style: AppTypography.numericSmall,
                                      ),
                                      if (state.matchedByPreviousPhoneIds.contains(sub.id))
                                        PreviousPhoneMatchBadge(currentPhone: sub.phone),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    RialAmountText(
                                      amount: sub.cachedBalance,
                                      showCreditSuffix: true,
                                    ),
                                    if (sub.zoneName.isNotEmpty)
                                      Text(sub.zoneName, style: AppTypography.caption),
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

    final Widget detailPane = _buildPaymentDetailPane(state);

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
                      onPressed: () {
                        ref.read(collectionControllerProvider.notifier).clearSelection();
                      },
                      icon: const Icon(Icons.arrow_back, size: 18),
                      label: const Text('العودة للبحث'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: detailPane),
            ],
          );
        }

        return AdaptiveMasterDetailLayout(
          master: searchPane,
          detail: detailPane,
        );
      },
    );
  }

  Widget _buildPaymentDetailPane(CollectionState state) {
    final LocalSubscriber? sub = state.selectedSubscriber;
    if (sub == null) {
      return const Center(
        child: Text(
          'اختر مشتركاً من القائمة لعرض الرصيد وتحصيل السند.',
          style: AppTypography.bodySecondary,
        ),
      );
    }

    final int enteredAmount = _parseExactYer(_amountController.text);
    final int remainingPreview = sub.cachedBalance - enteredAmount;
    final bool canCollect = state.guardrailDecision.canCollectCash;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!canCollect) ...<Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerTint,
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                border: Border.all(color: AppColors.danger, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    state.guardrailDecision.blockReasonArabic ??
                        'تم إيقاف التحصيل مؤقتاً حتى إتمام المزامنة.',
                    style: AppTypography.bodySecondary.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (widget.onSyncRequested != null) ...<Widget>[
                    const SizedBox(height: 10),
                    FieldActionButton(
                      label: 'مزامنة الآن',
                      variant: FieldButtonVariant.danger,
                      onPressed: widget.onSyncRequested,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          SectionCard(
            title: sub.fullName,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: const BorderRadius.all(Radius.circular(6)),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(state.selectedPlanName, style: AppTypography.caption),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Expanded(
                      child: Text('الرصيد الحالي:', style: AppTypography.bodySecondary),
                    ),
                    RialAmountText(
                      amount: sub.cachedBalance,
                      style: AppTypography.amountLarge,
                      showCreditSuffix: true,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'رقم العداد: ${sub.meterNumber}  •  آخر قراءة: ${sub.lastMeterReading.toStringAsFixed(2)} ك.و',
                  style: AppTypography.numericSmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: 'تحصيل سند قبض نقدي',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (state.errorMessage != null) ...<Widget>[
                  Text(
                    state.errorMessage!,
                    style: AppTypography.bodySecondary.copyWith(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (sub.cachedBalance > 0) ...<Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: canCollect
                              ? () {
                                  setState(() {
                                    _amountController.text = sub.cachedBalance.toString();
                                  });
                                }
                              : null,
                          child: Text('تسديد كامل المديونية (${sub.cachedBalance.toYemeniRial()})'),
                        ),
                      ),
                      if (sub.cachedBalance >= 2) ...<Widget>[
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: canCollect
                                ? () {
                                    setState(() {
                                      _amountController.text = (sub.cachedBalance ~/ 2).toString();
                                    });
                                  }
                                : null,
                            child: const Text('نصف المبلغ'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                const Text('المبلغ المدفوع (ريال يمني)', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(
                  controller: _amountController,
                  enabled: canCollect && !state.isSubmitting,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  style: AppTypography.amountMedium,
                  decoration: const InputDecoration(
                    hintText: 'أدخل المبلغ بالريال (يدعم الأرقام العربية)',
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      const Expanded(
                        child: Text('الرصيد المتبقي بعد السداد:', style: AppTypography.bodySecondary),
                      ),
                      const SizedBox(width: 8),
                      RialAmountText(amount: remainingPreview, showCreditSuffix: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FieldActionButton(
                  label: 'تحصيل وطباعة الإيصال',
                  icon: Icons.print_outlined,
                  isLoading: state.isSubmitting,
                  onPressed: canCollect && enteredAmount > 0 ? () => _handleCollect(state) : null,
                ),
              ],
            ),
          ),
          if (state.lastReceipt != null) ...<Widget>[
            const SizedBox(height: 14),
            SectionCard(
              title: 'معاينة الإيصال الصادر ${state.lastReceipt!.copyBadge}',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'رقم السند: ${state.lastReceipt!.localReceiptCode}',
                    style: AppTypography.numericSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'المدفوع: ${state.lastReceipt!.amountPaid.toYemeniRial()}  •  المتبقي: ${state.lastReceipt!.remainingBalance.toYemeniRial()}',
                    style: AppTypography.body,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تم إصدار السند بواسطة (المستلم): ${state.lastReceipt!.collectorFullName}',
                    style: AppTypography.fieldLabel.copyWith(color: AppColors.primaryNavy),
                  ),
                  if (state.printWarningMessage != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      state.printWarningMessage!,
                      style: AppTypography.caption.copyWith(color: AppColors.warning),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FieldActionButton(
                    label: 'إعادة طباعة [نسخة مكررة]',
                    variant: FieldButtonVariant.secondary,
                    icon: Icons.copy_outlined,
                    onPressed: () =>
                        ref.read(collectionControllerProvider.notifier).reprintLastReceipt(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
