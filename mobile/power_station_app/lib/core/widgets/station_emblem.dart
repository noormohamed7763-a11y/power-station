import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Official minimalist geometric utility emblem: institutional shield frame
/// enclosing a sharp lightning bolt motif. Vector-drawn via CustomPainter.
final class StationEmblem extends StatelessWidget {
  const StationEmblem({
    super.key,
    this.size = 56,
    this.inverted = false,
  });

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StationEmblemPainter(inverted: inverted),
      ),
    );
  }
}

final class _StationEmblemPainter extends CustomPainter {
  const _StationEmblemPainter({required this.inverted});

  final bool inverted;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Color shieldFill = inverted ? AppColors.surface : AppColors.primaryNavy;
    final Color shieldStroke = inverted ? AppColors.border : AppColors.accentBrass;
    final Color boltColor = inverted ? AppColors.primaryNavy : AppColors.surface;
    final Color accentLine = AppColors.accentBrass;

    // Official shield silhouette
    final Path shield = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.88, h * 0.18)
      ..lineTo(w * 0.88, h * 0.54)
      ..quadraticBezierTo(w * 0.88, h * 0.80, w * 0.50, h * 0.94)
      ..quadraticBezierTo(w * 0.12, h * 0.80, w * 0.12, h * 0.54)
      ..lineTo(w * 0.12, h * 0.18)
      ..close();

    final Paint fillPaint = Paint()
      ..color = shieldFill
      ..style = PaintingStyle.fill;
    canvas.drawPath(shield, fillPaint);

    final Paint strokePaint = Paint()
      ..color = shieldStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawPath(shield, strokePaint);

    // Subtle brass horizontal bar at top of shield
    final Paint barPaint = Paint()
      ..color = accentLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035;
    canvas.drawLine(
      Offset(w * 0.24, h * 0.24),
      Offset(w * 0.76, h * 0.24),
      barPaint,
    );

    // Sharp architectural utility bolt
    final Path bolt = Path()
      ..moveTo(w * 0.55, h * 0.30)
      ..lineTo(w * 0.34, h * 0.55)
      ..lineTo(w * 0.49, h * 0.55)
      ..lineTo(w * 0.45, h * 0.78)
      ..lineTo(w * 0.66, h * 0.51)
      ..lineTo(w * 0.51, h * 0.51)
      ..close();

    final Paint boltPaint = Paint()
      ..color = boltColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(bolt, boltPaint);
  }

  @override
  bool shouldRepaint(covariant _StationEmblemPainter oldDelegate) =>
      oldDelegate.inverted != inverted;
}
