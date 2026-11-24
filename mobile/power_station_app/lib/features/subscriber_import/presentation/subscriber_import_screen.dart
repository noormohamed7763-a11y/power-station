import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/section_card.dart';
import '../data/subscriber_import_repository.dart';
import 'subscriber_import_controller.dart';

final class SubscriberImportScreen extends ConsumerWidget {
  const SubscriberImportScreen({
    super.key,
    this.standaloneScaffold = false,
  });

  final bool standaloneScaffold;

  Future<void> _confirmAndCommit(
    BuildContext context,
    WidgetRef ref,
    SubscriberImportPreview preview,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('تأكيد اعتماد استيراد المشتركين', style: AppTypography.sectionTitle),
        content: Text(
          'سيتم استيراد ${preview.validCount} مشترك وإنشاء ${preview.newZonesToCreate.length} منطقة جديدة وتقييد الأرصدة الافتتاحية في دفعة واحدة. هل تريد الاعتماد؟',
          style: AppTypography.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('تراجع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد الاعتماد'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(subscriberImportControllerProvider.notifier).commitPreviewedFile();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SubscriberImportState state = ref.watch(subscriberImportControllerProvider);

    final String? savedTemplatePath = switch (state) {
      ImportIdle(:final String? savedTemplatePath) => savedTemplatePath,
      ImportPreviewReady(:final String? savedTemplatePath) => savedTemplatePath,
      _ => null,
    };

    final Widget body = ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        // Step 1 — Template & File Selection Card
        SectionCard(
          title: 'الخطوة 1: تجهيز ورفع ملف المشتركين (Excel / CSV)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'الأعمدة القياسية المدعومة: الاسم الكامل، رقم الهاتف، رقم العداد، المنطقة، خطة الاشتراك (اختياري)، القراءة السابقة، الرصيد الافتتاحي (عدد صحيح بالريال بدون تقريب).',
                style: AppTypography.bodySecondary,
              ),
              if (savedTemplatePath != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.successTint,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    border: Border.all(color: AppColors.success),
                  ),
                  child: Text(
                    'تم حفظ القالب في: $savedTemplatePath',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FieldActionButton(
                label: 'تحميل قالب الاستيراد القياسي',
                variant: FieldButtonVariant.secondary,
                icon: Icons.download_outlined,
                onPressed: () => ref
                    .read(subscriberImportControllerProvider.notifier)
                    .downloadTemplate(),
              ),
              const SizedBox(height: 10),
              FieldActionButton(
                label: 'اختيار ملف Excel / CSV',
                icon: Icons.upload_file_outlined,
                isLoading: state is ImportLoadingPreview,
                onPressed: state is ImportCommitting
                    ? null
                    : () => ref
                        .read(subscriberImportControllerProvider.notifier)
                        .pickAndPreviewFile(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // State-specific cards
        switch (state) {
          ImportIdle() => const SizedBox.shrink(),
          ImportLoadingPreview(:final String fileName) => SectionCard(
              title: 'جارٍ فحص الملف ($fileName)...',
              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ImportPreviewReady(:final String fileName, :final SubscriberImportPreview preview) =>
            _buildPreviewAndCommitSection(
              context,
              ref,
              fileName: fileName,
              preview: preview,
              isCommitting: false,
            ),
          ImportCommitting(:final String fileName, :final SubscriberImportPreview preview) =>
            _buildPreviewAndCommitSection(
              context,
              ref,
              fileName: fileName,
              preview: preview,
              isCommitting: true,
            ),
          ImportCompleted(
            :final String fileName,
            :final SubscriberImportCommitSummary summary,
          ) =>
            SectionCard(
              title: 'تم استيراد المشتركين بنجاح ($fileName)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.successTint,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(color: AppColors.success),
                    ),
                    child: Text(
                      'تم استيراد ${summary.importedCount} مشترك بنجاح ومزامنتهم محلياً.',
                      style: AppTypography.bodySecondary.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'المناطق الجديدة المُنشأة: ${summary.createdZonesCount}  •  قيود الأرصدة الافتتاحية: ${summary.openingLedgerEntriesCount}',
                    style: AppTypography.numericSmall,
                  ),
                  const SizedBox(height: 12),
                  FieldActionButton(
                    label: 'استيراد ملف آخر',
                    variant: FieldButtonVariant.secondary,
                    onPressed: () =>
                        ref.read(subscriberImportControllerProvider.notifier).reset(),
                  ),
                ],
              ),
            ),
          ImportError(:final String message) => SectionCard(
              title: 'تعذر إتمام عملية الاستيراد',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerTint,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Text(
                      message,
                      style: AppTypography.bodySecondary.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FieldActionButton(
                    label: 'إعادة المحاولة',
                    variant: FieldButtonVariant.secondary,
                    onPressed: () =>
                        ref.read(subscriberImportControllerProvider.notifier).reset(),
                  ),
                ],
              ),
            ),
        },
      ],
    );

    if (!standaloneScaffold) {
      return body;
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('استيراد المشتركين (Excel / CSV)')),
      body: body,
    );
  }

  Widget _buildPreviewAndCommitSection(
    BuildContext context,
    WidgetRef ref, {
    required String fileName,
    required SubscriberImportPreview preview,
    required bool isCommitting,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SectionCard(
          title: 'الخطوة 2: نتيجة الفحص المسبق بدون حفظ ($fileName)',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: <Widget>[
                  _statPill('إجمالي الصفوف', preview.totalRows, AppColors.primaryNavy),
                  _statPill('صفوف صالحة', preview.validCount, AppColors.success),
                  _statPill(
                    'صفوف بها أخطاء',
                    preview.invalidCount,
                    preview.invalidCount > 0 ? AppColors.danger : AppColors.primaryNavy,
                  ),
                  _statPill(
                    'مربعات جديدة ستُنشأ',
                    preview.newZonesToCreate.length,
                    AppColors.primaryNavy,
                  ),
                ],
              ),
              if (preview.newZonesToCreate.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  'المناطق الجديدة: ${preview.newZonesToCreate.join('، ')}',
                  style: AppTypography.bodySecondary,
                ),
              ],
            ],
          ),
        ),
        if (preview.invalidCount > 0) ...<Widget>[
          const SizedBox(height: 14),
          SectionCard(
            title: 'أخطاء التحقق في الصفوف (${preview.errors.length}) — يرجى تصحيحها قبل الاعتماد',
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: preview.errors.length,
              separatorBuilder: (_, _) => const Divider(height: 12),
              itemBuilder: (BuildContext context, int index) {
                final SubscriberImportRowError err = preview.errors[index];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.dangerTint,
                        borderRadius: const BorderRadius.all(Radius.circular(6)),
                        border: Border.all(color: AppColors.danger),
                      ),
                      child: Text(
                        'صف ${err.rowNumber}',
                        style: AppTypography.numericSmall.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${err.meterNumber.isNotEmpty ? '(${err.meterNumber}) ' : ''}${err.messages.join(' • ')}',
                        style: AppTypography.bodySecondary.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 14),
        FieldActionButton(
          label: 'اعتماد واستيراد المشتركين',
          icon: Icons.check_circle_outline,
          isLoading: isCommitting,
          onPressed: preview.canCommit && !isCommitting
              ? () => _confirmAndCommit(context, ref, preview)
              : null,
        ),
      ],
    );
  }

  Widget _statPill(String label, int value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: AppTypography.caption),
            const SizedBox(height: 2),
            Text(
              '$value',
              style: AppTypography.amountMedium.copyWith(
                color: color,
                fontFeatures: AppTypography.tabularFeatures,
              ),
            ),
          ],
        ),
      );
}
