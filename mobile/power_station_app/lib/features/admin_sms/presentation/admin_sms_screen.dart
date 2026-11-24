import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/section_card.dart';
import '../../admin_dashboard/domain/admin_dashboard_models.dart';
import '../data/admin_sms_repository.dart';
import 'admin_sms_controller.dart';

final class AdminSmsScreen extends ConsumerStatefulWidget {
  const AdminSmsScreen({
    super.key,
    this.standaloneScaffold = false,
  });

  final bool standaloneScaffold;

  @override
  ConsumerState<AdminSmsScreen> createState() => _AdminSmsScreenState();
}

final class _AdminSmsScreenState extends ConsumerState<AdminSmsScreen> {
  String? _feedbackBanner;
  bool _feedbackIsError = false;
  bool _isBusy = false;

  void _setFeedback(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _feedbackBanner = message;
      _feedbackIsError = isError;
    });
  }

  Future<void> _handleToggleSettings(
    SmsStatusSummary current, {
    bool? isSmsEnabled,
    bool? sendPhoneChangeAlertToOldNumber,
  }) async {
    setState(() => _isBusy = true);
    final AppResult<SmsStatusSummary> result =
        await ref.read(adminSmsControllerProvider.notifier).updateSettings(
              isSmsEnabled: isSmsEnabled ?? current.isSmsEnabled,
              sendPhoneChangeAlertToOldNumber:
                  sendPhoneChangeAlertToOldNumber ?? current.sendPhoneChangeAlertToOldNumber,
            );
    if (mounted) {
      setState(() => _isBusy = false);
    }
    switch (result) {
      case AppSuccess<SmsStatusSummary>():
        _setFeedback('تم تحديث إعدادات الرسائل النصية بنجاح.');
      case AppFailure<SmsStatusSummary>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  Future<void> _handleResumeGateway() async {
    setState(() => _isBusy = true);
    final AppResult<void> result =
        await ref.read(adminSmsControllerProvider.notifier).resumeGateway();
    if (mounted) {
      setState(() => _isBusy = false);
    }
    switch (result) {
      case AppSuccess<void>():
        _setFeedback('تم استئناف بوابة الرسائل وتصفير عداد الإخفاقات.');
      case AppFailure<void>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  Future<void> _handleRetryFailed() async {
    setState(() => _isBusy = true);
    final AppResult<int> result =
        await ref.read(adminSmsControllerProvider.notifier).retryFailed();
    if (mounted) {
      setState(() => _isBusy = false);
    }
    switch (result) {
      case AppSuccess<int>(:final int data):
        _setFeedback('تمت إعادة جدولة $data رسالة فاشلة للإرسال.');
      case AppFailure<int>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  Future<void> _confirmAndRotateGatewayKey() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('توليد / تدوير مفتاح البوابة', style: AppTypography.sectionTitle),
        content: const Text(
          'سيتم إصدار مفتاح جديد لبوابة إرسال الرسائل وإبطال المفتاح السابق فوراً. هل تريد المتابعة؟',
          style: AppTypography.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد التوليد'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _isBusy = true);
    final AppResult<RotatedGatewayKey> result =
        await ref.read(adminSmsControllerProvider.notifier).rotateGatewayKey();
    if (mounted) {
      setState(() => _isBusy = false);
    }

    switch (result) {
      case AppSuccess<RotatedGatewayKey>(:final RotatedGatewayKey data):
        if (!mounted) {
          return;
        }
        await _showOneTimeKeyDialog(data.plaintextApiKey);
      case AppFailure<RotatedGatewayKey>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  Future<void> _showOneTimeKeyDialog(String plaintextKey) async {
    bool copied = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) => StatefulBuilder(
        builder: (BuildContext context, void Function(void Function()) setDialogState) =>
            AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border),
          ),
          title: const Text('مفتاح بوابة الرسائل الجديد', style: AppTypography.sectionTitle),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.warningTint,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    border: Border.all(color: AppColors.warning),
                  ),
                  child: const Text(
                    'تنبيه أمني: انسخ هذا المفتاح الآن وضعه في تطبيق بوابة الرسائل؛ لن يُعرض مرة أخرى بعد إغلاق هذه النافذة.',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warning,
                    ),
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
                  child: SelectableText(
                    plaintextKey,
                    textDirection: TextDirection.ltr,
                    style: AppTypography.numericSmall.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                FieldActionButton(
                  label: copied ? 'تم نسخ المفتاح' : 'نسخ المفتاح',
                  variant: FieldButtonVariant.secondary,
                  icon: Icons.copy_outlined,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: plaintextKey));
                    setDialogState(() => copied = true);
                  },
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndDispatchDisconnectionWarnings() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('إرسال إنذارات الفصل للمستحقين', style: AppTypography.sectionTitle),
        content: const Text(
          'سيتم إدراج رسائل إنذار قبل الفصل لجميع المشتركين النشطين المستحقين للفصل (بدون تكرار لنفس اليوم). هل تريد المتابعة؟',
          style: AppTypography.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('تأكيد الإدراج'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _isBusy = true);
    final AppResult<DisconnectionWarningsDispatchResult> result =
        await ref.read(adminSmsControllerProvider.notifier).dispatchDisconnectionWarnings();
    if (mounted) {
      setState(() => _isBusy = false);
    }

    switch (result) {
      case AppSuccess<DisconnectionWarningsDispatchResult>(
          :final DisconnectionWarningsDispatchResult data,
        ):
        _setFeedback(
          'تم إدراج ${data.enqueuedCount} رسالة إنذار فصل في طابور الإرسال (تم تخطي ${data.skippedAlreadyQueuedCount} مرسلة اليوم).',
        );
      case AppFailure<DisconnectionWarningsDispatchResult>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<SmsOutboxOverview> asyncOverview =
        ref.watch(adminSmsControllerProvider);

    final Widget content = RefreshIndicator(
      onRefresh: () => ref.read(adminSmsControllerProvider.notifier).refresh(),
      child: asyncOverview.when(
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (Object error, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            SectionCard(
              title: 'تعذر تحميل إدارة الرسائل النصية',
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
                    onPressed: () => ref.read(adminSmsControllerProvider.notifier).refresh(),
                  ),
                ],
              ),
            ),
          ],
        ),
        data: (SmsOutboxOverview overview) => _buildLoadedBody(overview),
      ),
    );

    if (!widget.standaloneScaffold) {
      return content;
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: const Text('إدارة رسائل SMS وبوابة الإرسال')),
      body: content,
    );
  }

  Widget _buildLoadedBody(SmsOutboxOverview overview) {
    final SmsStatusSummary summary = overview.summary;
    final (String connLabel, Color connFg, Color connBg) = summary.isGatewayPaused
        ? ('متوقف مؤقتاً', AppColors.danger, AppColors.dangerTint)
        : summary.lastHeartbeatUtc != null
            ? ('متصل', AppColors.success, AppColors.successTint)
            : ('لم يتصل بعد', AppColors.warning, AppColors.warningTint);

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

        // 1. Gateway Health & Pause Alert Card
        SectionCard(
          title: 'حالة بوابة الإرسال (Android SMS Gateway)',
          trailing: _badge(connLabel, connFg, connBg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (summary.isGatewayPaused) ...<Widget>[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerTint,
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    border: Border.all(color: AppColors.danger, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        summary.alertMessageArabic ??
                            'توقفت بوابة الرسائل بعد 5 محاولات فاشلة متتالية — تحقق من رصيد الباقة أو الشبكة',
                        style: AppTypography.bodySecondary.copyWith(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      FieldActionButton(
                        label: 'استئناف البوابة',
                        variant: FieldButtonVariant.danger,
                        isLoading: _isBusy,
                        onPressed: _handleResumeGateway,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                'الإخفاقات المتتالية: ${summary.consecutiveFailures}  •  آخر نبض اتصال: '
                '${summary.lastHeartbeatUtc != null ? summary.lastHeartbeatUtc!.toLocal().toString().substring(0, 16) : 'غير مسجل'}',
                style: AppTypography.numericSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Metrics Row
        Row(
          children: <Widget>[
            Expanded(
              child: _metricCard(
                label: 'بانتظار الإرسال',
                count: summary.pendingCount,
                color: AppColors.primaryNavy,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricCard(
                label: 'مرسلة اليوم',
                count: summary.sentTodayCount,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricCard(
                label: 'فاشلة',
                count: summary.failedCount,
                color: summary.failedCount > 0 ? AppColors.danger : AppColors.primaryNavy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Settings & Gateway Key Card
        SectionCard(
          title: 'إعدادات الرسائل ومفتاح البوابة',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تفعيل إرسال رسائل SMS', style: AppTypography.fieldLabel),
                subtitle: const Text(
                  'إدراج رسائل الفواتير وسندات القبض تلقائياً عند المزامنة',
                  style: AppTypography.caption,
                ),
                value: summary.isSmsEnabled,
                onChanged: _isBusy
                    ? null
                    : (bool val) => _handleToggleSettings(summary, isSmsEnabled: val),
              ),
              const Divider(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'تنبيه الرقم القديم عند تغيير الهاتف',
                  style: AppTypography.fieldLabel,
                ),
                subtitle: const Text(
                  'إرسال إشعار أمني للرقم السابق عند تعديل رقم هاتف المشترك',
                  style: AppTypography.caption,
                ),
                value: summary.sendPhoneChangeAlertToOldNumber,
                onChanged: _isBusy
                    ? null
                    : (bool val) => _handleToggleSettings(
                          summary,
                          sendPhoneChangeAlertToOldNumber: val,
                        ),
              ),
              const SizedBox(height: 12),
              FieldActionButton(
                label: 'توليد / تدوير مفتاح البوابة (X-Gateway-Key)',
                variant: FieldButtonVariant.secondary,
                icon: Icons.vpn_key_outlined,
                isLoading: _isBusy,
                onPressed: _confirmAndRotateGatewayKey,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Quick Actions
        SectionCard(
          title: 'عمليات الطابور السريعة',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FieldActionButton(
                label: 'إعادة محاولة الفاشلة',
                variant: FieldButtonVariant.secondary,
                icon: Icons.refresh,
                isLoading: _isBusy,
                onPressed: _handleRetryFailed,
              ),
              const SizedBox(height: 10),
              FieldActionButton(
                label: 'إرسال إنذارات الفصل للمستحقين',
                icon: Icons.notification_important_outlined,
                isLoading: _isBusy,
                onPressed: _confirmAndDispatchDisconnectionWarnings,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. Outbox Queue List
        SectionCard(
          title: 'سجل وطابور الرسائل النصية (${overview.recentMessages.length})',
          child: overview.recentMessages.isEmpty
              ? const Text('لا توجد رسائل في الطابور حالياً.', style: AppTypography.bodySecondary)
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: overview.recentMessages.length,
                  separatorBuilder: (_, _) => const Divider(height: 16),
                  itemBuilder: (BuildContext context, int index) {
                    final SmsOutboxMessageItem item = overview.recentMessages[index];
                    final (Color priFg, Color priBg) = switch (item.priority) {
                      SmsPriority.critical => (AppColors.danger, AppColors.dangerTint),
                      SmsPriority.high => (AppColors.warning, AppColors.warningTint),
                      SmsPriority.normal => (AppColors.primaryNavy, AppColors.canvas),
                    };
                    final (Color stFg, Color stBg) = switch (item.status) {
                      SmsStatus.sent => (AppColors.success, AppColors.successTint),
                      SmsStatus.failed => (AppColors.danger, AppColors.dangerTint),
                      SmsStatus.claimed => (AppColors.warning, AppColors.warningTint),
                      SmsStatus.pending => (AppColors.primaryNavy, AppColors.canvas),
                    };

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${item.messageType.arabicLabel}  •  ${item.recipientPhone}',
                                style: AppTypography.numericSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _badge(item.priority.arabicLabel, priFg, priBg),
                            const SizedBox(width: 6),
                            _badge(item.status.arabicLabel, stFg, stBg),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(item.messageBody, style: AppTypography.bodySecondary),
                        if (item.lastError != null && item.lastError!.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            'سبب الفشل: ${item.lastError}',
                            style: AppTypography.caption.copyWith(color: AppColors.danger),
                          ),
                        ],
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _metricCard({
    required String label,
    required int count,
    required Color color,
  }) =>
      SectionCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: AppTypography.caption),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: AppTypography.amountMedium.copyWith(
                color: color,
                fontFeatures: AppTypography.tabularFeatures,
              ),
            ),
          ],
        ),
      );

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
