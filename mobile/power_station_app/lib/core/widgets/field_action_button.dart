import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum FieldButtonVariant {
  primary,
  secondary,
  danger,
}

/// High-contrast 52dp button designed for one-handed street operation under sunlight.
final class FieldActionButton extends StatelessWidget {
  const FieldActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = FieldButtonVariant.primary,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final FieldButtonVariant variant;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? effectiveOnPressed = isLoading ? null : onPressed;

    final Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: variant == FieldButtonVariant.secondary
                  ? AppColors.primaryNavy
                  : AppColors.surface,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );

    if (variant == FieldButtonVariant.secondary) {
      return OutlinedButton(
        onPressed: effectiveOnPressed,
        child: child,
      );
    }

    final Color bgColor =
        variant == FieldButtonVariant.danger ? AppColors.danger : AppColors.primaryNavy;

    return ElevatedButton(
      onPressed: effectiveOnPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: bgColor,
        foregroundColor: AppColors.surface,
        minimumSize: const Size(double.infinity, 52),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
      child: child,
    );
  }
}
