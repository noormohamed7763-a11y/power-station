import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/yemeni_phone_field.dart';
import '../../../database/app_database.dart';
import '../data/subscribers_repository.dart';
import 'subscribers_controller.dart';

/// Official dialog for offline Write-Ahead subscriber phone updates, including
/// non-blocking multi-meter phone overlap confirmation and online phone history.
final class UpdateSubscriberPhoneDialog extends ConsumerStatefulWidget {
  const UpdateSubscriberPhoneDialog({
    super.key,
    required this.subscriber,
    this.phoneHistory = const <PhoneHistoryEntryModel>[],
  });

  final LocalSubscriber subscriber;
  final List<PhoneHistoryEntryModel> phoneHistory;

  static Future<LocalSubscriber?> show(
    BuildContext context, {
    required LocalSubscriber subscriber,
    List<PhoneHistoryEntryModel> phoneHistory = const <PhoneHistoryEntryModel>[],
  }) =>
      showDialog<LocalSubscriber>(
        context: context,
        builder: (BuildContext dialogContext) => UpdateSubscriberPhoneDialog(
          subscriber: subscriber,
          phoneHistory: phoneHistory,
        ),
      );

  @override
  ConsumerState<UpdateSubscriberPhoneDialog> createState() =>
      _UpdateSubscriberPhoneDialogState();
}

final class _UpdateSubscriberPhoneDialogState
    extends ConsumerState<UpdateSubscriberPhoneDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _reasonCtrl = TextEditingController();
  LocalSubscriber? _pendingOverlapOwner;
  late List<PhoneHistoryEntryModel> _history;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _history = widget.phoneHistory;
    Future<void>.microtask(_fetchRemoteHistory);
  }

  Future<void> _fetchRemoteHistory() async {
    final List<PhoneHistoryEntryModel> remote = await ref
        .read(subscribersControllerProvider.notifier)
        .loadPhoneHistory(widget.subscriber.id);
    if (mounted && remote.isNotEmpty) {
      setState(() => _history = remote);
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _validateAndSubmit({required bool confirmedOverlap}) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final String reason = _reasonCtrl.text.trim();
    if (reason.isEmpty) {
      setState(() => _errorText = 'يرجى إدخال سبب تغيير رقم الهاتف.');
      return;
    }

    final SubscribersController controller =
        ref.read(subscribersControllerProvider.notifier);

    if (!confirmedOverlap) {
      final UnmodifiableListView<LocalSubscriber> overlaps =
          await controller.checkPhoneOverlap(
        newPhone: _phoneCtrl.text,
        excludeSubscriberId: widget.subscriber.id,
      );

      if (overlaps.isNotEmpty) {
        if (mounted) {
          setState(() {
            _pendingOverlapOwner = overlaps.first;
            _errorText = null;
          });
        }
        return;
      }
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final LocalSubscriber updated = await controller.updateSubscriberPhone(
        subscriberId: widget.subscriber.id,
        newPhone: _phoneCtrl.text,
        reason: reason,
      );
      if (mounted) {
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
        'تحديث رقم هاتف المشترك — ${widget.subscriber.fullName}',
        style: AppTypography.sectionTitle,
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'الرقم الحالي: ${widget.subscriber.phone}'
                  '${widget.subscriber.previousPhone != null ? '  •  السابق: ${widget.subscriber.previousPhone}' : ''}',
                  style: AppTypography.numericSmall,
                ),
                const SizedBox(height: 12),
                YemeniPhoneField(
                  controller: _phoneCtrl,
                  label: 'رقم الهاتف الجديد',
                ),
                const SizedBox(height: 10),
                const Text('سبب التغيير (إلزامي)', style: AppTypography.fieldLabel),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _reasonCtrl,
                  decoration: const InputDecoration(
                    hintText: 'مثال: تغيير شريحة المشترك / توحيد رقم المالك',
                  ),
                  validator: (String? v) =>
                      v == null || v.trim().isEmpty ? 'سبب التغيير مطلوب.' : null,
                ),
                if (_pendingOverlapOwner != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningTint,
                      borderRadius: const BorderRadius.all(Radius.circular(8)),
                      border: Border.all(color: AppColors.warning, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'هذا الرقم مرتبط مسبقاً بعداد رقم [${_pendingOverlapOwner!.meterNumber}] باسم [${_pendingOverlapOwner!.fullName}]، هل هما لنفس المشترك؟',
                          style: AppTypography.bodySecondary.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() => _pendingOverlapOwner = null),
                              child: const Text('تعديل الرقم'),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _saving
                                  ? null
                                  : () => _validateAndSubmit(confirmedOverlap: true),
                              child: const Text('نعم، تأكيد الحفظ'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                if (_errorText != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    _errorText!,
                    style: AppTypography.caption.copyWith(color: AppColors.danger),
                  ),
                ],
                if (_history.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  const Text('سجل تغييرات الهاتف السابقة', style: AppTypography.fieldLabel),
                  const SizedBox(height: 6),
                  ..._history.take(5).map(
                        (PhoneHistoryEntryModel h) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            '${h.oldPhone} -> ${h.newPhone} (${h.reason})',
                            style: AppTypography.numericSmall,
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        if (_pendingOverlapOwner == null)
          TextButton(
            onPressed: _saving ? null : () => _validateAndSubmit(confirmedOverlap: false),
            child: const Text('حفظ الرقم الجديد'),
          ),
      ],
    );
  }
}
