import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Institutional muted-amber badge shown when a subscriber search hit matched via
/// `previousPhone` instead of the current `phone`.
final class PreviousPhoneMatchBadge extends StatelessWidget {
  const PreviousPhoneMatchBadge({
    super.key,
    required this.currentPhone,
  });

  final String currentPhone;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.warningTint,
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        border: Border.all(color: AppColors.warning, width: 1),
      ),
      child: Text(
        '[تم تحديث الرقم إلى: $currentPhone]',
        style: AppTypography.caption.copyWith(
          color: AppColors.warning,
          fontWeight: FontWeight.w700,
          fontFeatures: AppTypography.tabularFeatures,
        ),
      ),
    );
  }
}
