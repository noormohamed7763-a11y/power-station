import 'package:flutter/material.dart';

/// Traditional, institutional color palette designed for Yemeni utility accounting
/// and high-contrast readability under direct outdoor sunlight.
final class AppColors {
  const AppColors._();

  // Institutional Brand Palette
  static const Color primaryNavy = Color(0xFF13293D);
  static const Color primaryNavyDark = Color(0xFF0C1C2B);
  static const Color accentBrass = Color(0xFFB45309);

  // Neutral Surfaces & Borders
  static const Color canvas = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD8E0E8);
  static const Color divider = Color(0xFFE5EBF0);

  // High-Contrast Typography
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);

  // Institutional Semantics
  static const Color success = Color(0xFF15803D);
  static const Color successTint = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFB45309);
  static const Color warningTint = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerTint = Color(0xFFFEF2F2);
}
