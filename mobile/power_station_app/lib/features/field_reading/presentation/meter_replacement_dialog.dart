import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/domain_enums.dart';
import '../../../core/extensions/yemeni_string_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../database/app_database.dart';
import 'field_reading_controller.dart';

/// Official dialog for offline/online Meter Replacement (`BurntOrFaulty`)
/// or Meter Rollover (`9999 -> 0000`), returning the updated [LocalSubscriber].
final class MeterReplacementDialog extends ConsumerStatefulWidget {
  const MeterReplacementDialog({
    super.key,
    required this.subscriber,
  });

  final LocalSubscriber subscriber;

  static Future<LocalSubscriber?> show(
    BuildContext context, {
    required LocalSubscriber subscriber,
  }) =>
      showDialog<LocalSubscriber>(
        context: context,
        builder: (BuildContext dialogContext) =>
            MeterReplacementDialog(subscriber: subscriber),
      );

  @override
  ConsumerState<MeterReplacementDialog> createState() => _MeterReplacementDialogState();
}

final class _MeterReplacementDialogState extends ConsumerState<MeterReplacementDialog> {
  MeterReplacementType _type = MeterReplacementType.burntOrFaulty;
  late final TextEditingController _newMeterCtrl;
  late final TextEditingController _oldFinalCtrl;
  late final TextEditingController _newInitialCtrl;
  late final TextEditingController _reasonCtrl;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _newMeterCtrl = TextEditingController();
    _oldFinalCtrl = TextEditingController(
      text: widget.subscriber.lastMeterReading.toStringAsFixed(2),
    );
    _newInitialCtrl = TextEditingController(text: '0');
    _reasonCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _newMeterCtrl.dispose();
    _oldFinalCtrl.dispose();
    _newInitialCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _onTypeChanged(MeterReplacementType next) {
    setState(() {
      _type = next;
      _errorText = null;
      if (next == MeterReplacementType.rollover9999To0000 &&
          _reasonCtrl.text.trim().isEmpty) {
        _reasonCtrl.text = 'اكتمال دورة العداد 9999 إلى 0000';
      }
    });
  }

  Future<void> _submit() async {
    final double? oldFinal = double.tryParse(_oldFinalCtrl.text.normalizeDigits().trim());
    final double? newInitial = double.tryParse(_newInitialCtrl.text.normalizeDigits().trim());
    final String reason = _reasonCtrl.text.trim();
    final String newMeter = _newMeterCtrl.text.normalizeDigits().trim();

    if (oldFinal == null || oldFinal < 0 || newInitial == null || newInitial < 0) {
      setState(() => _errorText = 'يرجى إدخال قراءات صحيحة غير سالبة.');
      return;
    }

    if (_type == MeterReplacementType.burntOrFaulty && newMeter.isEmpty) {
      setState(() => _errorText = 'يرجى إدخال رقم العداد الجديد.');
      return;
    }

    if (reason.isEmpty) {
      setState(() => _errorText = 'يرجى إدخال سبب العملية.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final LocalSubscriber? updated =
          await ref.read(fieldReadingControllerProvider.notifier).replaceMeter(
                subscriberId: widget.subscriber.id,
                replacementType: _type,
                newMeterNumber: _type == MeterReplacementType.burntOrFaulty
                    ? newMeter
                    : widget.subscriber.meterNumber,
                oldMeterFinalReading: oldFinal,
                newMeterInitialReading: newInitial,
                reason: reason,
              );

      if (mounted && updated != null) {
        Navigator.of(context).pop(updated);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = e
              .toString()
              .replaceFirst('Bad state: ', '')
              .replaceFirst('Invalid argument(s): ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Text(
        'تبديل / تصفير عداد — ${widget.subscriber.fullName}',
        style: AppTypography.sectionTitle,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'العداد الحالي: ${widget.subscriber.meterNumber}  •  آخر قراءة: ${widget.subscriber.lastMeterReading.toStringAsFixed(2)}',
                style: AppTypography.numericSmall,
              ),
              const SizedBox(height: 12),
              SegmentedButton<MeterReplacementType>(
                segments: const <ButtonSegment<MeterReplacementType>>[
                  ButtonSegment<MeterReplacementType>(
                    value: MeterReplacementType.burntOrFaulty,
                    label: Text('تبديل عداد تالف / محروق'),
                  ),
                  ButtonSegment<MeterReplacementType>(
                    value: MeterReplacementType.rollover9999To0000,
                    label: Text('تصفير / دوران العداد (9999 -> 0000)'),
                  ),
                ],
                selected: <MeterReplacementType>{_type},
                onSelectionChanged: (Set<MeterReplacementType> s) =>
                    _onTypeChanged(s.first),
              ),
              if (_type == MeterReplacementType.burntOrFaulty) ...<Widget>[
                const SizedBox(height: 12),
                const Text('رقم العداد الجديد', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                TextField(
                  controller: _newMeterCtrl,
                  decoration: const InputDecoration(hintText: 'أدخل رقم العداد الجديد'),
                ),
              ],
              const SizedBox(height: 10),
              const Text('آخر قراءة للعداد السابق (ك.و)', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _oldFinalCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.numericSmall,
              ),
              const SizedBox(height: 10),
              const Text('القراءة الافتتاحية للعداد الجديد / بعد التصفير (ك.و)',
                  style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _newInitialCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: AppTypography.numericSmall,
              ),
              const SizedBox(height: 10),
              const Text('سبب العملية', style: AppTypography.fieldLabel),
              const SizedBox(height: 6),
              TextField(
                controller: _reasonCtrl,
                decoration: const InputDecoration(
                  hintText: 'مثال: احتراق العداد القديم / اكتمال دورة 9999',
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: AppTypography.bodySecondary.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: _saving ? null : _submit,
          child: const Text('اعتماد وحفظ محلياً'),
        ),
      ],
    );
  }
}
