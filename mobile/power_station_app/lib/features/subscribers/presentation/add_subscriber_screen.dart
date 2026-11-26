import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/field_action_button.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/yemeni_phone_field.dart';
import '../../../database/app_database.dart';
import '../../../database/daos/subscriber_dao.dart';
import 'subscribers_controller.dart';

final class _ZoneOption {
  const _ZoneOption({required this.id, required this.name});
  final int id;
  final String name;
}

/// Dedicated 3-section institutional form for registering a new subscriber.
final class AddSubscriberScreen extends ConsumerStatefulWidget {
  const AddSubscriberScreen({super.key});

  @override
  ConsumerState<AddSubscriberScreen> createState() => _AddSubscriberScreenState();
}

final class _AddSubscriberScreenState extends ConsumerState<AddSubscriberScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _meterCtrl = TextEditingController();
  final TextEditingController _routeSeqCtrl = TextEditingController(text: '1');
  final TextEditingController _initialReadingCtrl = TextEditingController(text: '0');
  final TextEditingController _openingBalanceCtrl = TextEditingController(text: '0');

  List<_ZoneOption> _zones = const <_ZoneOption>[
    _ZoneOption(id: 1, name: 'المنطقة الرئيسية'),
  ];
  List<LocalSubscriptionPlan> _plans = const <LocalSubscriptionPlan>[];
  int _selectedZoneId = 1;
  int _selectedPlanId = 1;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadDropdownData);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _meterCtrl.dispose();
    _routeSeqCtrl.dispose();
    _initialReadingCtrl.dispose();
    _openingBalanceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDropdownData() async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final List<SubscriberSearchMatch> matches =
        await ref.read(subscribersRepositoryProvider).searchWithMatches('', limit: 500);
    final List<LocalSubscriptionPlan> plans = await db.sessionDao.getAllPlans();

    final Map<int, String> zoneMap = <int, String>{};
    int maxSeq = 0;
    for (final SubscriberSearchMatch m in matches) {
      final LocalSubscriber s = m.subscriber;
      zoneMap.putIfAbsent(
        s.zoneId,
        () => s.zoneName.isNotEmpty ? s.zoneName : 'المربع ${s.zoneId}',
      );
      if (s.routeSequence > maxSeq) {
        maxSeq = s.routeSequence;
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      if (zoneMap.isNotEmpty) {
        _zones = zoneMap.entries
            .map((MapEntry<int, String> e) => _ZoneOption(id: e.key, name: e.value))
            .toList(growable: false);
        _selectedZoneId = _zones.first.id;
      }
      if (plans.isNotEmpty) {
        _plans = plans;
        _selectedPlanId = plans.first.id;
      }
      _routeSeqCtrl.text = '${maxSeq + 1}';
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final int routeSeq = int.tryParse(_routeSeqCtrl.text.normalizeDigits().trim()) ?? 1;
    final double initReading =
        double.tryParse(_initialReadingCtrl.text.normalizeDigits().trim()) ?? 0;
    final int openingBalance =
        int.tryParse(_openingBalanceCtrl.text.normalizeDigits().trim()) ?? 0;

    final AppResult<LocalSubscriber> result =
        await ref.read(subscribersControllerProvider.notifier).createSubscriber(
              zoneId: _selectedZoneId,
              subscriptionPlanId: _selectedPlanId,
              routeSequence: routeSeq > 0 ? routeSeq : 1,
              fullName: _nameCtrl.text,
              phone: _phoneCtrl.text,
              meterNumber: _meterCtrl.text,
              initialMeterReading: initReading,
              openingBalance: openingBalance,
            );

    if (!mounted) {
      return;
    }

    switch (result) {
      case AppSuccess<LocalSubscriber>():
        Navigator.of(context).pop(true);
      case AppFailure<LocalSubscriber>(:final String message):
        setState(() {
          _isSaving = false;
          _errorMessage = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: const Text('إضافة مشترك جديد')),
        body: Form(
          key: _formKey,
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    if (_errorMessage != null) ...<Widget>[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerTint,
                          borderRadius: const BorderRadius.all(Radius.circular(8)),
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: AppTypography.bodySecondary.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1. Subscriber & Contact Information
                    SectionCard(
                      title: '1. بيانات المشترك والاتصال',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Text('الاسم الكامل', style: AppTypography.fieldLabel),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameCtrl,
                            enabled: !_isSaving,
                            decoration: const InputDecoration(
                              hintText: 'مثال: أحمد محمد علي القاضي',
                            ),
                            validator: (String? v) =>
                                v == null || v.trim().isEmpty ? 'الاسم الكامل مطلوب.' : null,
                          ),
                          const SizedBox(height: 12),
                          YemeniPhoneField(
                            controller: _phoneCtrl,
                            label: 'رقم الهاتف اليمني',
                            enabled: !_isSaving,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Meter & Route Sequence
                    SectionCard(
                      title: '2. العداد وخط السير',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Text('رقم العداد', style: AppTypography.fieldLabel),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _meterCtrl,
                            enabled: !_isSaving,
                            style: AppTypography.numericSmall,
                            decoration: const InputDecoration(hintText: 'مثال: M-1042'),
                            validator: (String? v) =>
                                v == null || v.trim().isEmpty ? 'رقم العداد مطلوب.' : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text('المربع / خط السير', style: AppTypography.fieldLabel),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<int>(
                                      initialValue: _selectedZoneId,
                                      items: _zones
                                          .map(
                                            (_ZoneOption z) => DropdownMenuItem<int>(
                                              value: z.id,
                                              child: Text(z.name, overflow: TextOverflow.ellipsis),
                                            ),
                                          )
                                          .toList(growable: false),
                                      onChanged: _isSaving
                                          ? null
                                          : (int? v) {
                                              if (v != null) {
                                                setState(() => _selectedZoneId = v);
                                              }
                                            },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text('ترتيب السير', style: AppTypography.fieldLabel),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _routeSeqCtrl,
                                      enabled: !_isSaving,
                                      keyboardType: TextInputType.number,
                                      style: AppTypography.numericSmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Subscription Plan & Opening Balance
                    SectionCard(
                      title: '3. خطة الاشتراك والرصيد الافتتاحي',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          const Text('خطة الاشتراك', style: AppTypography.fieldLabel),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<int>(
                            initialValue: _plans.isEmpty ? 1 : _selectedPlanId,
                            items: _plans.isEmpty
                                ? const <DropdownMenuItem<int>>[
                                    DropdownMenuItem<int>(
                                      value: 1,
                                      child: Text('التعرفة الموحدة للكيلووات'),
                                    ),
                                  ]
                                : _plans
                                    .map(
                                      (LocalSubscriptionPlan p) => DropdownMenuItem<int>(
                                        value: p.id,
                                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                                      ),
                                    )
                                    .toList(growable: false),
                            onChanged: _isSaving
                                ? null
                                : (int? v) {
                                    if (v != null) {
                                      setState(() => _selectedPlanId = v);
                                    }
                                  },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text('القراءة الأولية', style: AppTypography.fieldLabel),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _initialReadingCtrl,
                                      enabled: !_isSaving,
                                      keyboardType: const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      style: AppTypography.numericSmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Text(
                                      'الرصيد الافتتاحي (ريال)',
                                      style: AppTypography.fieldLabel,
                                    ),
                                    const SizedBox(height: 6),
                                    TextFormField(
                                      controller: _openingBalanceCtrl,
                                      enabled: !_isSaving,
                                      keyboardType: TextInputType.number,
                                      style: AppTypography.numericSmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Fixed Bottom Institutional Submit Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border, width: 1)),
                ),
                child: SafeArea(
                  top: false,
                  child: FieldActionButton(
                    label: 'حفظ وإضافة المشترك',
                    isLoading: _isSaving,
                    onPressed: _submit,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
