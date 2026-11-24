import 'package:flutter/material.dart';

import '../extensions/currency_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Displays an exact integer Yemeni Rial amount with tabular figures and
/// institutional semantic coloring:
/// - Debt (`> 0`): Crimson (`#B91C1C`)
/// - Settled (`== 0`): Institutional Navy (`#13293D`)
/// - Credit / Overpayment (`< 0`): Forest Green (`#15803D`)
final class RialAmountText extends StatelessWidget {
  const RialAmountText({
    super.key,
    required this.amount,
    this.style,
    this.useSemanticColor = true,
    this.showCreditSuffix = false,
  });

  final int amount;
  final TextStyle? style;
  final bool useSemanticColor;
  final bool showCreditSuffix;

  static Color semanticColorFor(int amount) {
    if (amount > 0) {
      return AppColors.danger;
    }
    if (amount < 0) {
      return AppColors.success;
    }
    return AppColors.primaryNavy;
  }

  @override
  Widget build(BuildContext context) {
    final TextStyle baseStyle = style ?? AppTypography.amountMedium;
    final Color resolvedColor =
        useSemanticColor ? semanticColorFor(amount) : (baseStyle.color ?? AppColors.textPrimary);

    final String formatted = amount < 0 && showCreditSuffix
        ? '${amount.abs().toYemeniRial()} (رصيد له)'
        : amount.toYemeniRial();

    return Text(
      formatted,
      style: baseStyle.copyWith(
        color: resolvedColor,
        fontFeatures: AppTypography.tabularFeatures,
      ),
    );
  }
}
