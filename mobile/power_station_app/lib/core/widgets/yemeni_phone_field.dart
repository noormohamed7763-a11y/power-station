import 'package:flutter/material.dart';

import '../extensions/yemeni_string_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Traditional top-labeled Yemeni mobile number input supporting Eastern Arabic (٠-٩)
/// and ASCII digits with deterministic validation (77/78/73/71/70).
final class YemeniPhoneField extends StatelessWidget {
  const YemeniPhoneField({
    super.key,
    required this.controller,
    this.label = 'رقم هاتف الموظف',
    this.hintText = '77xxxxxxx',
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String hintText;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  static String? validateYemeniPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'يرجى إدخال رقم الهاتف.';
    }
    if (!value.isValidYemeniPhone) {
      return 'رقم الهاتف اليمني غير صالح (يجب أن يبدأ بـ 77 أو 78 أو 73 أو 71 أو 70).';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTypography.fieldLabel),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          style: AppTypography.body.copyWith(
            fontFeatures: AppTypography.tabularFeatures,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(
              Icons.phone_outlined,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ),
          validator: validateYemeniPhone,
        ),
      ],
    );
  }
}
