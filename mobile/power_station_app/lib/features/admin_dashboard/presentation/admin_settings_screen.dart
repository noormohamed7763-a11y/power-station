import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/errors/app_result.dart';
import '../../../core/extensions/currency_extensions.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/printing/printer_setup_dialog.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/yemeni_phone_field.dart';
import '../../../database/app_database.dart';
import '../../admin_sms/presentation/admin_sms_screen.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../subscriber_import/presentation/subscriber_import_screen.dart';
import '../domain/admin_dashboard_models.dart';
import 'admin_dashboard_controller.dart';

final class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

final class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  final TextEditingController _kwhPriceCtrl = TextEditingController(text: '450');
  final TextEditingController _weeklyFeeCtrl = TextEditingController(text: '500');
  final TextEditingController _minChargeCtrl = TextEditingController(text: '1500');
  final TextEditingController _disconnectDebtCtrl = TextEditingController(text: '30000');
  final TextEditingController _disconnectWeeksCtrl = TextEditingController(text: '3');
  final TextEditingController _offlineCashCapCtrl = TextEditingController(text: '250000');
  final TextEditingController _offlineHoursCapCtrl = TextEditingController(text: '24');

  bool _enableOfflineCashCap = false;
  bool _enableOfflineHoursCap = false;
  bool _isSavingSettings = false;
  String? _activeCycleName;
  int _activeLockedPrice = 0;
  List<LocalSubscriptionPlan> _plans = const <LocalSubscriptionPlan>[];
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadLocalConfig);
  }

  @override
  void dispose() {
    _kwhPriceCtrl.dispose();
    _weeklyFeeCtrl.dispose();
    _minChargeCtrl.dispose();
    _disconnectDebtCtrl.dispose();
    _disconnectWeeksCtrl.dispose();
    _offlineCashCapCtrl.dispose();
    _offlineHoursCapCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLocalConfig() async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final LocalSessionConfig? session = await db.sessionDao.getSessionConfig();
    final List<LocalSubscriptionPlan> plans = await db.sessionDao.getAllPlans();

    if (!mounted) {
      return;
    }

    setState(() {
      _plans = plans;
      if (session != null) {
        _activeCycleName = session.activeCycleName;
        _activeLockedPrice = session.activeLockedKwhPrice;
        if (session.activeLockedKwhPrice > 0) {
          _kwhPriceCtrl.text = session.activeLockedKwhPrice.toString();
        }
        _disconnectDebtCtrl.text = session.disconnectionThreshold.toString();
        _disconnectWeeksCtrl.text = session.maxOverdueWeeks.toString();
        _enableOfflineCashCap = session.maxOfflineCashLimit != null;
        if (session.maxOfflineCashLimit != null) {
          _offlineCashCapCtrl.text = session.maxOfflineCashLimit.toString();
        }
        _enableOfflineHoursCap = session.maxOfflineHoursLimit != null;
        if (session.maxOfflineHoursLimit != null) {
          _offlineHoursCapCtrl.text = session.maxOfflineHoursLimit.toString();
        }
      }
    });
  }

  void _setFeedback(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _feedback = message;
      _feedbackIsError = isError;
    });
  }

  int _parseInt(String raw) => int.tryParse(raw.normalizeDigits().trim()) ?? 0;

  Future<void> _confirmToggleEmployeeStatus(EmployeeCustodySummary emp, bool newStatus) async {
    if (!newStatus) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => AlertDialog(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text('إيقاف حساب ${emp.fullName}', style: AppTypography.sectionTitle),
          content: const Text(
            'سيتم إيقاف الموظف فوراً ومنعه من التحصيل الجديد مع السماح برفع سنداته المعلقة.',
            style: AppTypography.body,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('تراجع'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('تأكيد الإيقاف'),
            ),
          ],
        ),
      );
      if (confirmed != true) {
        return;
      }
    }

    final AppResult<void> result = await ref
        .read(adminRepositoryProvider)
        .toggleEmployeeStatus(employeeUserId: emp.employeeUserId, isActive: newStatus);

    switch (result) {
      case AppSuccess<void>():
        await ref.read(adminDashboardControllerProvider.notifier).refresh();
        _setFeedback(
          newStatus ? 'تم تفعيل حساب ${emp.fullName}.' : 'تم إيقاف حساب ${emp.fullName} فوراً.',
        );
      case AppFailure<void>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  Future<void> _openCreateEmployeeDialog() async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController phoneCtrl = TextEditingController();
    final TextEditingController passCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('إضافة موظف جديد', style: AppTypography.sectionTitle),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text('الاسم الكامل', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextFormField(
                controller: nameCtrl,
                validator: (String? v) => v == null || v.trim().isEmpty ? 'الاسم مطلوب.' : null,
              ),
              const SizedBox(height: 10),
              YemeniPhoneField(controller: phoneCtrl),
              const SizedBox(height: 10),
              const Text('كلمة المرور', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                validator: (String? v) =>
                    v == null || v.length < 6 ? 'كلمة المرور 6 أحرف على الأقل.' : null,
              ),
            ],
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
              Navigator.of(dialogContext).pop();
              final AppResult<EmployeeCustodySummary> result =
                  await ref.read(adminRepositoryProvider).createEmployee(
                        fullName: nameCtrl.text,
                        phone: phoneCtrl.text,
                        password: passCtrl.text,
                      );
              switch (result) {
                case AppSuccess<EmployeeCustodySummary>():
                  await ref.read(adminDashboardControllerProvider.notifier).refresh();
                  _setFeedback('تم إنشاء حساب الموظف بنجاح.');
                case AppFailure<EmployeeCustodySummary>(:final String message):
                  _setFeedback(message, isError: true);
              }
            },
            child: const Text('إنشاء الحساب'),
          ),
        ],
      ),
    );
  }

  Future<void> _openNewBillingCycleDialog() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController priceCtrl = TextEditingController(text: _kwhPriceCtrl.text);

    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text('فتح دورة فوترة أسبوعية جديدة', style: AppTypography.sectionTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text('اسم الدورة', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(hintText: 'مثال: الأسبوع 48 - نوفمبر'),
            ),
            const SizedBox(height: 10),
            const Text('سعر الكيلووات المقفل للدورة (ريال)', style: AppTypography.fieldLabel),
            const SizedBox(height: 6),
            TextField(controller: priceCtrl, keyboardType: TextInputType.number),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () async {
              final int price = _parseInt(priceCtrl.text);
              if (nameCtrl.text.trim().isEmpty || price <= 0) {
                return;
              }
              Navigator.of(dialogContext).pop();
              final AppResult<int> result =
                  await ref.read(adminRepositoryProvider).openBillingCycle(
                        cycleName: nameCtrl.text,
                        lockedKwhPrice: price,
                      );
              switch (result) {
                case AppSuccess<int>():
                  setState(() {
                    _activeCycleName = nameCtrl.text.trim();
                    _activeLockedPrice = price;
                  });
                  _setFeedback('تم فتح دورة الفوترة الجديدة وتثبيت السعر بنجاح.');
                case AppFailure<int>(:final String message):
                  _setFeedback(message, isError: true);
              }
            },
            child: const Text('فتح الدورة'),
          ),
        ],
      ),
    );
  }

  Future<void> _openCreatePlanDialog() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController amountCtrl = TextEditingController(text: '0');
    final TextEditingController fixedFeeCtrl = TextEditingController(text: '500');
    SubscriptionPlanType selectedType = SubscriptionPlanType.standardUnifiedKwh;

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
          title: const Text('إضافة خطة اشتراك', style: AppTypography.sectionTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text('اسم الخطة', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'مثال: مقطوعية 2 أمبير')),
                const SizedBox(height: 10),
                const Text('نوع التعرفة', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                DropdownButtonFormField<SubscriptionPlanType>(
                  initialValue: selectedType,
                  items: const <DropdownMenuItem<SubscriptionPlanType>>[
                    DropdownMenuItem<SubscriptionPlanType>(
                      value: SubscriptionPlanType.standardUnifiedKwh,
                      child: Text('تعرفة موحدة للكيلووات'),
                    ),
                    DropdownMenuItem<SubscriptionPlanType>(
                      value: SubscriptionPlanType.fixedFlatRate,
                      child: Text('مقطوعية / أمبير ثابت'),
                    ),
                    DropdownMenuItem<SubscriptionPlanType>(
                      value: SubscriptionPlanType.customKwhRate,
                      child: Text('تعرفة خاصة للكيلووات'),
                    ),
                    DropdownMenuItem<SubscriptionPlanType>(
                      value: SubscriptionPlanType.exemptOrSubsidized,
                      child: Text('معفى / مدعوم'),
                    ),
                  ],
                  onChanged: (SubscriptionPlanType? val) {
                    if (val != null) {
                      setDialogState(() => selectedType = val);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  switch (selectedType) {
                    SubscriptionPlanType.fixedFlatRate => 'المبلغ الأسبوعي المقطوع (ريال)',
                    SubscriptionPlanType.customKwhRate => 'سعر الكيلووات المخصص (ريال)',
                    SubscriptionPlanType.exemptOrSubsidized => 'مبلغ الدعم الأسبوعي (0 = إعفاء كامل)',
                    SubscriptionPlanType.standardUnifiedKwh => 'الحد الأدنى للفاتورة (ريال)',
                  },
                  style: AppTypography.fieldLabel,
                ),
                const SizedBox(height: 6),
                TextField(controller: amountCtrl, keyboardType: TextInputType.number),
                const SizedBox(height: 10),
                const Text('الرسوم الثابتة الأسبوعية (ريال)', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(controller: fixedFeeCtrl, keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  return;
                }
                final int val = _parseInt(amountCtrl.text);
                final int fee = _parseInt(fixedFeeCtrl.text);
                Navigator.of(dialogContext).pop();

                final AppResult<int> result =
                    await ref.read(adminRepositoryProvider).createSubscriptionPlan(
                          name: nameCtrl.text,
                          planType: selectedType,
                          customKwhPrice:
                              selectedType == SubscriptionPlanType.customKwhRate ? val : null,
                          fixedWeeklyAmount:
                              selectedType == SubscriptionPlanType.fixedFlatRate ? val : null,
                          minimumCharge:
                              selectedType == SubscriptionPlanType.standardUnifiedKwh ? val : 0,
                          discountAmount:
                              selectedType == SubscriptionPlanType.exemptOrSubsidized ? val : 0,
                          weeklyFixedFee: fee,
                        );

                switch (result) {
                  case AppSuccess<int>():
                    _setFeedback('تم إنشاء خطة الاشتراك بنجاح.');
                  case AppFailure<int>(:final String message):
                    _setFeedback(message, isError: true);
                }
              },
              child: const Text('حفظ الخطة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveStationSettings() async {
    setState(() => _isSavingSettings = true);
    final int? cashCap = _enableOfflineCashCap ? _parseInt(_offlineCashCapCtrl.text) : null;
    final int? hoursCap = _enableOfflineHoursCap ? _parseInt(_offlineHoursCapCtrl.text) : null;

    final AppResult<void> result =
        await ref.read(adminRepositoryProvider).updateStationSettings(
              defaultKwhPrice: _parseInt(_kwhPriceCtrl.text),
              weeklyFixedFee: _parseInt(_weeklyFeeCtrl.text),
              minimumCharge: _parseInt(_minChargeCtrl.text),
              disconnectionThreshold: _parseInt(_disconnectDebtCtrl.text),
              maxOverdueWeeks: _parseInt(_disconnectWeeksCtrl.text),
              maxOfflineCashLimit: cashCap,
              maxOfflineHoursLimit: hoursCap,
            );

    if (mounted) {
      setState(() => _isSavingSettings = false);
    }

    switch (result) {
      case AppSuccess<void>():
        _setFeedback('تم حفظ إعدادات المحطة والضوابط بنجاح.');
      case AppFailure<void>(:final String message):
        _setFeedback(message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AdminDashboardSnapshot> dashboardAsync =
        ref.watch(adminDashboardControllerProvider);
    final List<EmployeeCustodySummary> employees =
        dashboardAsync.valueOrNull?.employeeCustodies ?? const <EmployeeCustodySummary>[];
    final LicenseSummary? license = dashboardAsync.valueOrNull?.license;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (_feedback != null) ...<Widget>[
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
              _feedback!,
              style: AppTypography.bodySecondary.copyWith(
                color: _feedbackIsError ? AppColors.danger : AppColors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (license != null) ...<Widget>[
          _buildLicenseStatusCard(license),
          const SizedBox(height: 14),
        ],

        // 1. Employees & Instant Kill Switch
        SectionCard(
          title: 'إدارة الموظفين',
          trailing: TextButton.icon(
            onPressed: _openCreateEmployeeDialog,
            icon: const Icon(Icons.person_add_alt_1, size: 18),
            label: const Text('إضافة موظف جديد'),
          ),
          child: employees.isEmpty
              ? const Text('لا يوجد موظفون مسجلون حالياً.', style: AppTypography.bodySecondary)
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: employees.length,
                  separatorBuilder: (_, _) => const Divider(height: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final EmployeeCustodySummary emp = employees[index];
                    return SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(emp.fullName, style: AppTypography.fieldLabel),
                      subtitle: Text(
                        '${emp.phone}  •  ${emp.isActive ? 'نشط' : 'موقوف'}',
                        style: AppTypography.numericSmall.copyWith(
                          color: emp.isActive ? AppColors.success : AppColors.danger,
                        ),
                      ),
                      value: emp.isActive,
                      onChanged: (bool val) => _confirmToggleEmployeeStatus(emp, val),
                    );
                  },
                ),
        ),
        const SizedBox(height: 14),

        // 2. Weekly Billing Cycles
        SectionCard(
          title: 'دورات الفوترة الأسبوعية',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _activeCycleName == null
                    ? 'لا توجد دورة مفتوحة مسجلة محلياً.'
                    : 'الدورة المفتوحة: $_activeCycleName (${_activeLockedPrice.toYemeniRial()} / ك.و)',
                style: AppTypography.body,
              ),
              const SizedBox(height: 12),
              FieldActionButton(
                label: 'فتح دورة أسبوعية جديدة',
                variant: FieldButtonVariant.secondary,
                onPressed: _openNewBillingCycleDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Subscription Plans
        SectionCard(
          title: 'خطط الاشتراك',
          trailing: TextButton.icon(
            onPressed: _openCreatePlanDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('خطة جديدة'),
          ),
          child: _plans.isEmpty
              ? const Text('يتم تحميل الخطط عند المزامنة مع الخادم.', style: AppTypography.bodySecondary)
              : Column(
                  children: _plans
                      .map(
                        (LocalSubscriptionPlan p) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(p.name, style: AppTypography.fieldLabel),
                          subtitle: Text(
                            'رسوم ثابتة: ${p.weeklyFixedFee.toYemeniRial()}  •  حد أدنى: ${p.minimumCharge.toYemeniRial()}',
                            style: AppTypography.numericSmall,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
        ),
        const SizedBox(height: 14),

        // 4. Station Settings & Optional Offline Guardrails
        SectionCard(
          title: 'إعدادات المحطة والضوابط',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _labeledNumberField('سعر الكيلووات الافتراضي (ريال)', _kwhPriceCtrl),
              const SizedBox(height: 10),
              _labeledNumberField('الرسوم الثابتة الأسبوعية (ريال)', _weeklyFeeCtrl),
              const SizedBox(height: 10),
              _labeledNumberField('الحد الأدنى للفاتورة (ريال)', _minChargeCtrl),
              const Divider(height: 24),
              _labeledNumberField('سقف مديونية الفصل (ريال - 0 للتعطيل)', _disconnectDebtCtrl),
              const SizedBox(height: 10),
              _labeledNumberField('الحد الأقصى لأسابيع التأخير (0 للتعطيل)', _disconnectWeeksCtrl),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('سقف الكاش بدون إنترنت', style: AppTypography.fieldLabel),
                subtitle: const Text('إيقاف طباعة السندات عند بلوغ سقف التحصيل دون مزامنة', style: AppTypography.caption),
                value: _enableOfflineCashCap,
                onChanged: (bool v) => setState(() => _enableOfflineCashCap = v),
              ),
              if (_enableOfflineCashCap) ...<Widget>[
                TextField(
                  controller: _offlineCashCapCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'الحد الأقصى بالريال اليمني'),
                ),
                const SizedBox(height: 8),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('سقف الساعات بدون إنترنت', style: AppTypography.fieldLabel),
                subtitle: const Text('إيقاف طباعة السندات بعد مرور عدد ساعات دون مزامنة', style: AppTypography.caption),
                value: _enableOfflineHoursCap,
                onChanged: (bool v) => setState(() => _enableOfflineHoursCap = v),
              ),
              if (_enableOfflineHoursCap) ...<Widget>[
                TextField(
                  controller: _offlineHoursCapCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'الحد الأقصى بالساعات'),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),
              FieldActionButton(
                label: 'حفظ إعدادات المحطة',
                isLoading: _isSavingSettings,
                onPressed: _saveStationSettings,
              ),
              const Divider(height: 28),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.sms_outlined, color: AppColors.primaryNavy),
                title: const Text('إدارة رسائل SMS وبوابة الإرسال', style: AppTypography.fieldLabel),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdminSmsScreen(standaloneScaffold: true),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.upload_file_outlined, color: AppColors.primaryNavy),
                title: const Text('استيراد المشتركين جماعياً (Excel / CSV)',
                    style: AppTypography.fieldLabel),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriberImportScreen(standaloneScaffold: true),
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.print_outlined, color: AppColors.primaryNavy),
                title: const Text('إعداد الطابعة الحرارية (Bluetooth)', style: AppTypography.fieldLabel),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (_) => PrinterSetupDialog(
                    printerService: ref.read(thermalPrinterServiceProvider),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FieldActionButton(
                label: 'تسجيل الخروج',
                variant: FieldButtonVariant.danger,
                icon: Icons.logout,
                onPressed: () => ref.read(authControllerProvider.notifier).logout(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLicenseStatusCard(LicenseSummary license) {
    final Color statusFg = switch (license.status) {
      LicenseStatus.active => AppColors.success,
      LicenseStatus.gracePeriod => AppColors.warning,
      LicenseStatus.expired || LicenseStatus.suspended => AppColors.danger,
    };
    final Color statusBg = switch (license.status) {
      LicenseStatus.active => AppColors.successTint,
      LicenseStatus.gracePeriod => AppColors.warningTint,
      LicenseStatus.expired || LicenseStatus.suspended => AppColors.dangerTint,
    };
    final String expiryDateStr = license.isPerpetual
        ? 'ترخيص دائم'
        : '${license.expiresAtUtc.year}-${license.expiresAtUtc.month.toString().padLeft(2, '0')}-${license.expiresAtUtc.day.toString().padLeft(2, '0')}';

    return SectionCard(
      title: 'حالة الترخيص والاشتراك',
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: statusBg,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          border: Border.all(color: statusFg.withValues(alpha: 0.45)),
        ),
        child: Text(
          license.status.arabicLabel,
          style: AppTypography.caption.copyWith(
            color: statusFg,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text('تاريخ الانتهاء', style: AppTypography.bodySecondary),
              ),
              Text(
                expiryDateStr,
                style: AppTypography.numericSmall.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (!license.isPerpetual) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                const Expanded(
                  child: Text('الأيام المتبقية', style: AppTypography.bodySecondary),
                ),
                Text(
                  '${license.daysRemaining} يوم',
                  style: AppTypography.numericSmall.copyWith(
                    color: statusFg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
          if (license.arabicNotice != null && license.arabicNotice!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              license.arabicNotice!,
              style: AppTypography.caption.copyWith(color: statusFg, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _labeledNumberField(String label, TextEditingController controller) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: AppTypography.fieldLabel),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: AppTypography.numericSmall,
          ),
        ],
      );
}
