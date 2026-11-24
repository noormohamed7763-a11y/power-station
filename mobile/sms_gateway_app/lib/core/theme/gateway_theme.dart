import 'package:flutter/material.dart';

final class GatewayColors {
  const GatewayColors._();

  static const Color primaryNavy = Color(0xFF13293D);
  static const Color accentBrass = Color(0xFFB45309);

  static const Color canvas = Color(0xFFF4F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD8E0E8);
  static const Color divider = Color(0xFFE5EBF0);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);

  static const Color success = Color(0xFF15803D);
  static const Color successTint = Color(0xFFECFDF3);
  static const Color warning = Color(0xFFB45309);
  static const Color warningTint = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerTint = Color(0xFFFEF2F2);
}

final class GatewayTypography {
  const GatewayTypography._();

  static const String fontFamily = 'Cairo';

  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: GatewayColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle fieldLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: GatewayColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: GatewayColors.textPrimary,
    height: 1.5,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: GatewayColors.textSecondary,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: GatewayColors.textMuted,
    height: 1.4,
  );

  static const TextStyle metricLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: GatewayColors.textPrimary,
    fontFeatures: tabularFeatures,
    height: 1.3,
  );

  static const TextStyle numericSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: GatewayColors.textSecondary,
    fontFeatures: tabularFeatures,
    height: 1.35,
  );
}

final class GatewayTheme {
  const GatewayTheme._();

  static ThemeData light() {
    const ColorScheme scheme = ColorScheme.light(
      primary: GatewayColors.primaryNavy,
      onPrimary: GatewayColors.surface,
      secondary: GatewayColors.accentBrass,
      onSecondary: GatewayColors.surface,
      error: GatewayColors.danger,
      onError: GatewayColors.surface,
      surface: GatewayColors.surface,
      onSurface: GatewayColors.textPrimary,
      outline: GatewayColors.border,
    );

    const OutlineInputBorder baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
      borderSide: BorderSide(color: GatewayColors.border, width: 1),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: GatewayTypography.fontFamily,
      scaffoldBackgroundColor: GatewayColors.canvas,
      dividerColor: GatewayColors.divider,
      dividerTheme: const DividerThemeData(
        color: GatewayColors.divider,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: GatewayColors.primaryNavy,
        foregroundColor: GatewayColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: GatewayTypography.fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: GatewayColors.surface,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: GatewayColors.surface,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: baseBorder,
        enabledBorder: baseBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: GatewayColors.primaryNavy, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: GatewayColors.primaryNavy,
          foregroundColor: GatewayColors.surface,
          disabledBackgroundColor: GatewayColors.border,
          disabledForegroundColor: GatewayColors.textMuted,
          elevation: 0,
          minimumSize: const Size(88, 52),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          textStyle: const TextStyle(
            fontFamily: GatewayTypography.fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: GatewayColors.primaryNavy,
          side: const BorderSide(color: GatewayColors.border, width: 1),
          minimumSize: const Size(88, 46),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          textStyle: const TextStyle(
            fontFamily: GatewayTypography.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
