import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../extensions/currency_extensions.dart';
import '../theme/app_typography.dart';
import 'esc_pos_raster_encoder.dart';
import 'receipt_data.dart';

/// Off-screen renderer converting [ReceiptData] into a crisp 1-bit high-contrast
/// monochrome bitmap (384px for 58mm or 576px for 80mm) using bundled Cairo RTL typography.
final class ReceiptBitmapRenderer {
  const ReceiptBitmapRenderer();

  Future<MonochromeBitmap> render(
    ReceiptData data, {
    ThermalPaperWidth paperWidth = ThermalPaperWidth.mm58,
  }) async {
    final int width = paperWidth.pixelWidth;
    final bool isWide = paperWidth == ThermalPaperWidth.mm80;
    final double padding = isWide ? 16 : 10;
    final double contentWidth = width - (padding * 2);
    final double baseFontSize = isWide ? 22 : 17;
    final double titleFontSize = isWide ? 28 : 21;
    final double smallFontSize = isWide ? 18 : 14;

    // First pass: measure total height accurately on an off-screen recorder
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);

    // Paint generous white background first (cropped to exact final height)
    final Paint whitePaint = Paint()..color = Colors.white;
    canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), 2400), whitePaint);

    double y = padding;

    // 1. Station Name + Phone + Copy Badge
    y = _drawCenteredText(
      canvas,
      data.stationName,
      y: y,
      width: width.toDouble(),
      padding: padding,
      fontSize: titleFontSize,
      fontWeight: FontWeight.w700,
    );
    y = _drawCenteredText(
      canvas,
      'هاتف: ${data.stationPhone}',
      y: y + 2,
      width: width.toDouble(),
      padding: padding,
      fontSize: smallFontSize,
      fontWeight: FontWeight.w600,
    );
    y = _drawCenteredText(
      canvas,
      data.copyBadge,
      y: y + 4,
      width: width.toDouble(),
      padding: padding,
      fontSize: baseFontSize,
      fontWeight: FontWeight.w700,
    );

    y = _drawDivider(canvas, y + 8, width.toDouble(), padding);

    // 2. Receipt Code + Date/Time
    final DateTime localTime = data.collectedAtUtc.toLocal();
    final String formattedDate =
        '${localTime.year}-${_two(localTime.month)}-${_two(localTime.day)} '
        '${_two(localTime.hour)}:${_two(localTime.minute)}';

    y = _drawKeyValueRow(
      canvas,
      label: 'رقم السند:',
      value: data.localReceiptCode,
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: smallFontSize,
    );
    y = _drawKeyValueRow(
      canvas,
      label: 'التاريخ:',
      value: formattedDate,
      y: y + 4,
      width: width.toDouble(),
      padding: padding,
      fontSize: smallFontSize,
    );

    y = _drawDivider(canvas, y + 8, width.toDouble(), padding);

    // 3. Subscriber Info
    y = _drawKeyValueRow(
      canvas,
      label: 'المشترك:',
      value: data.subscriberName,
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: baseFontSize,
      boldValue: true,
    );
    y = _drawKeyValueRow(
      canvas,
      label: 'رقم العداد:',
      value: data.meterNumber,
      y: y + 4,
      width: width.toDouble(),
      padding: padding,
      fontSize: smallFontSize,
    );
    if (data.zoneName.isNotEmpty) {
      y = _drawKeyValueRow(
        canvas,
        label: 'الحارة:',
        value: data.zoneName,
        y: y + 4,
        width: width.toDouble(),
        padding: padding,
        fontSize: smallFontSize,
      );
    }

    // 4. Optional Reading Snapshot + Financial Summary
    if (data.hasReadingSnapshot) {
      y = _drawDivider(canvas, y + 8, width.toDouble(), padding);
      y = _drawKeyValueRow(
        canvas,
        label: 'القراءة السابقة:',
        value: data.previousReading!.toStringAsFixed(2),
        y: y + 6,
        width: width.toDouble(),
        padding: padding,
        fontSize: smallFontSize,
      );
      y = _drawKeyValueRow(
        canvas,
        label: 'القراءة الحالية:',
        value: data.currentReading!.toStringAsFixed(2),
        y: y + 4,
        width: width.toDouble(),
        padding: padding,
        fontSize: smallFontSize,
      );
      y = _drawKeyValueRow(
        canvas,
        label: 'الاستهلاك (ك.و):',
        value: data.consumption!.toStringAsFixed(2),
        y: y + 4,
        width: width.toDouble(),
        padding: padding,
        fontSize: smallFontSize,
      );
    }

    y = _drawDivider(canvas, y + 8, width.toDouble(), padding);

    y = _drawKeyValueRow(
      canvas,
      label: 'الرصيد السابق:',
      value: data.previousBalance.toYemeniRial(),
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: smallFontSize,
    );
    y = _drawKeyValueRow(
      canvas,
      label: 'المبلغ المدفوع:',
      value: data.amountPaid.toYemeniRial(),
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: baseFontSize + 2,
      boldValue: true,
    );
    y = _drawKeyValueRow(
      canvas,
      label: 'الرصيد المتبقي:',
      value: data.remainingBalance.toYemeniRial(),
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: baseFontSize,
      boldValue: true,
    );

    if (data.isOfflineStale) {
      y = _drawCenteredText(
        canvas,
        'ملاحظة: الرصيد محسوب محلياً قبل المزامنة الأخيرة.',
        y: y + 8,
        width: width.toDouble(),
        padding: padding,
        fontSize: smallFontSize - 2,
        fontWeight: FontWeight.w500,
      );
    }

    y = _drawDivider(canvas, y + 10, width.toDouble(), padding);

    // 5. Mandatory Collector Attribution
    y = _drawCenteredText(
      canvas,
      'المستلم: ${data.collectorFullName}',
      y: y + 6,
      width: width.toDouble(),
      padding: padding,
      fontSize: baseFontSize,
      fontWeight: FontWeight.w700,
    );

    // Guard content width usage
    assert(contentWidth > 0);
    final int finalHeight = (y + padding + 12).ceil();

    final ui.Picture picture = recorder.endRecording();
    final ui.Image image = await picture.toImage(width, finalHeight);
    final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    picture.dispose();

    if (byteData == null) {
      throw StateError('تعذر تحويل الإيصال إلى صورة أحادية اللون.');
    }

    return EscPosRasterEncoder.packRgbaTo1Bit(
      rgbaBytes: byteData.buffer.asUint8List(),
      width: width,
      height: finalHeight,
    );
  }

  double _drawCenteredText(
    Canvas canvas,
    String text, {
    required double y,
    required double width,
    required double padding,
    required double fontSize,
    required FontWeight fontWeight,
  }) {
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: Colors.black,
          fontFeatures: AppTypography.tabularFeatures,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: width - (padding * 2));

    final double dx = (width - painter.width) / 2;
    painter.paint(canvas, Offset(dx, y));
    return y + painter.height;
  }

  double _drawKeyValueRow(
    Canvas canvas, {
    required String label,
    required String value,
    required double y,
    required double width,
    required double padding,
    required double fontSize,
    bool boldValue = false,
  }) {
    final double maxHalf = (width - (padding * 2)) * 0.60;

    final TextPainter labelPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: maxHalf);

    final TextPainter valuePainter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          fontWeight: boldValue ? FontWeight.w700 : FontWeight.w600,
          color: Colors.black,
          fontFeatures: AppTypography.tabularFeatures,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: width - (padding * 2) - labelPainter.width - 6);

    // RTL row: label anchored right, value anchored left
    labelPainter.paint(canvas, Offset(width - padding - labelPainter.width, y));
    valuePainter.paint(canvas, Offset(padding, y));

    final double rowHeight =
        labelPainter.height > valuePainter.height ? labelPainter.height : valuePainter.height;
    return y + rowHeight;
  }

  double _drawDivider(Canvas canvas, double y, double width, double padding) {
    final Paint paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2;
    canvas.drawLine(Offset(padding, y), Offset(width - padding, y), paint);
    return y + 4;
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}
