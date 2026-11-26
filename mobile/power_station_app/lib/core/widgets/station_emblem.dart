import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Official minimalist geometric utility emblem: institutional shield frame
/// enclosing a sharp gold/navy lightning bolt motif. Vector-drawn via CustomPainter.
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

    final Color shieldFill = inverted ? AppColors.primaryNavy : AppColors.primaryNavy;
    final Color shieldStroke = inverted ? AppColors.surface : AppColors.accentBrass;
    final Color boltColor = inverted ? AppColors.accentBrass : AppColors.surface;

    // Official shield silhouette
    final Path shield = Path()
      ..moveTo(w * 0.50, h * 0.06)
      ..lineTo(w * 0.86, h * 0.19)
      ..lineTo(w * 0.86, h * 0.54)
      ..quadraticBezierTo(w * 0.86, h * 0.80, w * 0.50, h * 0.94)
      ..quadraticBezierTo(w * 0.14, h * 0.80, w * 0.14, h * 0.54)
      ..lineTo(w * 0.14, h * 0.19)
      ..close();

    final Paint fillPaint = Paint()
      ..color = shieldFill
      ..style = PaintingStyle.fill;
    canvas.drawPath(shield, fillPaint);

    final Paint strokePaint = Paint()
      ..color = shieldStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.055
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(shield, strokePaint);

    // Sharp architectural utility bolt
    final Path bolt = Path()
      ..moveTo(w * 0.58, h * 0.18)
      ..lineTo(w * 0.30, h * 0.54)
      ..lineTo(w * 0.48, h * 0.54)
      ..lineTo(w * 0.42, h * 0.82)
      ..lineTo(w * 0.70, h * 0.46)
      ..lineTo(w * 0.52, h * 0.46)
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
