import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/extensions/currency_extensions.dart';
import '../../../core/printing/printer_setup_dialog.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/receipt_code_generator.dart';
import '../../../core/widgets/rial_amount_text.dart';
import '../../../core/widgets/section_card.dart';
import 'custody_controller.dart';

final class EmployeeCustodyScreen extends ConsumerStatefulWidget {
  const EmployeeCustodyScreen({
    super.key,
    required this.employeeUserId,
  });

  final int employeeUserId;

  @override
  ConsumerState<EmployeeCustodyScreen> createState() => _EmployeeCustodyScreenState();
}

final class _EmployeeCustodyScreenState extends ConsumerState<EmployeeCustodyScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(
      () => ref.read(custodyControllerProvider.notifier).loadCustody(widget.employeeUserId),
    );
  }

  Future<void> _openCancellationDialog(EmployeeReceiptItem item) async {
    final TextEditingController reasonController = TextEditingController();
    String? localError;

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, void Function(void Function()) setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: AppColors.border),
              ),
              title: Text(
                'طلب إلغاء سند (${item.localReceiptCode})',
                style: AppTypography.sectionTitle,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.warningTint,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'تنبيه: يبقى المبلغ (${item.amountPaid.toYemeniRial()}) في عهدتك حتى اعتماد المدير بعد مراجعة الإيصال الورقي الملغى.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('سبب الإلغاء (إجباري)', style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  TextField(
                    controller: reasonController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'مثال: خطأ في إدخال المبلغ المدفوع',
                    ),
                  ),
                  if (localError != null) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      localError!,
                      style: AppTypography.caption.copyWith(color: AppColors.danger),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('تراجع'),
                ),
                TextButton(
                  onPressed: () async {
                    final String reason = reasonController.text.trim();
                    if (reason.isEmpty) {
                      setDialogState(() => localError = 'يرجى إدخال سبب طلب الإلغاء.');
                      return;
                    }
                    Navigator.of(dialogContext).pop();
                    await ref.read(custodyControllerProvider.notifier).requestCancellation(
                          clientReceiptUuid: item.clientReceiptUuid,
                          reason: reason,
                        );
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  child: const Text('تأكيد طلب الإلغاء'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openPrinterSetup() async {
    await showDialog<void>(
      context: context,
      builder: (_) => PrinterSetupDialog(
        printerService: ref.read(thermalPrinterServiceProvider),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final EmployeeCustodyState state = ref.watch(custodyControllerProvider);
    final bool pinEnabled = ref.watch(quickPinLockEnabledProvider);
    final printerSettings = ref.watch(thermalPrinterServiceProvider).settings;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SectionCard(
            title: 'عهدتي النقدية الشخصية',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    const Text('إجمالي العهدة بيدك:', style: AppTypography.fieldLabel),
                    RialAmountText(
                      amount: state.totalCustodyInHand,
                      style: AppTypography.amountLarge,
                      useSemanticColor: false,
                    ),
                  ],
                ),
                const Divider(height: 20),
                _summaryRow('السندات النشطة:', state.activeCustodyTotal.toYemeniRial()),
                _summaryRow(
                  'بانتظار اعتماد الإلغاء (ضمن العهدة):',
                  state.pendingCancellationTotal.toYemeniRial(),
                ),
                _summaryRow('عمليات غير متزامنة:', '${state.unsyncedCount}'),
                _summaryRow(
                  'آخر مزامنة:',
                  state.lastSyncAtUtc == null
                      ? 'لم تتم المزامنة بعد'
                      : state.lastSyncAtUtc!.toLocal().toString().substring(0, 16),
                ),
              ],
            ),
          ),
          if (state.statusMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(color: AppColors.primaryNavy),
              ),
              child: Text(state.statusMessage!, style: AppTypography.bodySecondary),
            ),
          ],
          const SizedBox(height: 14),
          SectionCard(
            title: 'إعدادات الجهاز والطابعة',
            child: Column(
              children: <Widget>[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.print_outlined, color: AppColors.primaryNavy),
                  title: const Text('إعداد الطابعة الحرارية (Bluetooth)', style: AppTypography.fieldLabel),
                  subtitle: Text(
                    printerSettings.hasSelectedPrinter
                        ? '${printerSettings.selectedDeviceName} (${printerSettings.paperWidth.label})'
                        : 'لم يتم اختيار طابعة بعد (${printerSettings.paperWidth.label})',
                    style: AppTypography.caption,
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: _openPrinterSetup,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('قفل التطبيق السريع (PIN 4 أرقام)', style: AppTypography.fieldLabel),
                  subtitle: const Text(
                    'معطل افتراضياً لسرعة التحصيل في الشارع',
                    style: AppTypography.caption,
                  ),
                  value: pinEnabled,
                  onChanged: (bool value) {
                    ref.read(quickPinLockEnabledProvider.notifier).state = value;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionCard(
            title: 'سجل سنداتي (${state.receipts.length})',
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : state.receipts.isEmpty
                    ? const Text(
                        'لا توجد سندات محصلة محلياً حتى الآن.',
                        style: AppTypography.bodySecondary,
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.receipts.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (BuildContext context, int index) {
                          final EmployeeReceiptItem item = state.receipts[index];
                          final bool isPendingCancel =
                              item.status == PaymentStatus.pendingCancellation;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(item.subscriberName, style: AppTypography.fieldLabel),
                                        Text(
                                          '${item.localReceiptCode}  •  ${ReceiptCodeGenerator.copyBadge(item.printCount)}',
                                          style: AppTypography.numericSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  RialAmountText(
                                    amount: item.amountPaid,
                                    useSemanticColor: false,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: <Widget>[
                                  _statusBadge(
                                    isPendingCancel ? 'بانتظار اعتماد الإلغاء' : 'نشط',
                                    isPendingCancel ? AppColors.warning : AppColors.success,
                                    isPendingCancel ? AppColors.warningTint : AppColors.successTint,
                                  ),
                                  const SizedBox(width: 6),
                                  _statusBadge(
                                    item.syncStatus == SyncStatus.synced ? 'متزامن' : 'محلي',
                                    item.syncStatus == SyncStatus.synced
                                        ? AppColors.primaryNavy
                                        : AppColors.textSecondary,
                                    AppColors.canvas,
                                  ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () => ref
                                        .read(custodyControllerProvider.notifier)
                                        .reprintReceipt(item),
                                    child: const Text('إعادة طباعة'),
                                  ),
                                  if (!isPendingCancel)
                                    TextButton(
                                      onPressed: () => _openCancellationDialog(item),
                                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                                      child: const Text('طلب إلغاء سند'),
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

  Widget _summaryRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(label, style: AppTypography.bodySecondary),
            Text(value, style: AppTypography.numericSmall),
          ],
        ),
      );

  Widget _statusBadge(String label, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          border: Border.all(color: fg.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(color: fg, fontWeight: FontWeight.w700),
        ),
      );
}
