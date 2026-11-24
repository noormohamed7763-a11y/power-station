import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/printing/esc_pos_raster_encoder.dart';
import 'package:power_station_app/core/printing/receipt_data.dart';

void main() {
  group('EscPosRasterEncoder & ReceiptData', () {
    test('encodes 58mm (384px -> 48 bytes/row) with exact ESC @ and GS v 0 framing', () {
      expect(ThermalPaperWidth.mm58.pixelWidth, 384);
      expect(EscPosRasterEncoder.expectedBytesPerRow(ThermalPaperWidth.mm58), 48);

      const int height = 10;
      final MonochromeBitmap bitmap = MonochromeBitmap(
        width: ThermalPaperWidth.mm58.pixelWidth,
        height: height,
        packedBytes: Uint8List(48 * height),
      );

      final Uint8List bytes = EscPosRasterEncoder.encode(bitmap, feedLines: 4, cutPaper: true);

      // ESC @ init header
      expect(bytes[0], 0x1B);
      expect(bytes[1], 0x40);

      // GS v 0 m xL xH yL yH
      expect(bytes[2], 0x1D);
      expect(bytes[3], 0x76);
      expect(bytes[4], 0x30);
      expect(bytes[5], 0x00);
      expect(bytes[6], 48); // xL = 48 bytes/row
      expect(bytes[7], 0); // xH = 0
      expect(bytes[8], 10); // yL = 10 rows
      expect(bytes[9], 0); // yH = 0

      // Total length = 2 (ESC @) + 8 (GS v 0 header) + 480 (bitmap) + 3 (ESC d 4) + 4 (GS V 66 0)
      expect(bytes.length, 2 + 8 + 480 + 3 + 4);

      // Trailing partial cut command GS V 66 0
      expect(bytes.sublist(bytes.length - 4), const <int>[0x1D, 0x56, 0x42, 0x00]);
    });

    test('encodes 80mm (576px -> 72 bytes/row) width framing accurately', () {
      expect(ThermalPaperWidth.mm80.pixelWidth, 576);
      expect(EscPosRasterEncoder.expectedBytesPerRow(ThermalPaperWidth.mm80), 72);

      const int height = 260; // tests yH > 0 (260 = 0x0104)
      final MonochromeBitmap bitmap = MonochromeBitmap(
        width: ThermalPaperWidth.mm80.pixelWidth,
        height: height,
        packedBytes: Uint8List(72 * height),
      );

      final Uint8List bytes = EscPosRasterEncoder.encode(bitmap, cutPaper: false);

      expect(bytes[6], 72); // xL
      expect(bytes[7], 0); // xH
      expect(bytes[8], 4); // yL (260 & 0xFF)
      expect(bytes[9], 1); // yH (260 >> 8)
      expect(bytes.length, 2 + 8 + (72 * 260) + 3);
    });

    test('packRgbaTo1Bit maps black pixels to 1 and white pixels to 0', () {
      // 8x1 row: alternating black, white, black, white, black, white, black, white -> 0b10101010 = 0xAA
      final Uint8List rgba = Uint8List(8 * 4);
      for (int x = 0; x < 8; x++) {
        final int val = x.isEven ? 0 : 255;
        rgba[x * 4] = val;
        rgba[x * 4 + 1] = val;
        rgba[x * 4 + 2] = val;
        rgba[x * 4 + 3] = 255;
      }

      final MonochromeBitmap packed = EscPosRasterEncoder.packRgbaTo1Bit(
        rgbaBytes: rgba,
        width: 8,
        height: 1,
      );

      expect(packed.packedBytes, const <int>[0xAA]);
    });

    test('ReceiptData copyBadge distinguishes original vs copy reprints', () {
      final DateTime now = DateTime.utc(2026, 11, 24, 10, 0);
      final ReceiptData original = ReceiptData(
        stationName: 'محطة النور',
        stationPhone: '777000100',
        localReceiptCode: 'U3-A9-00001',
        collectedAtUtc: now,
        subscriberName: 'سالم علي',
        meterNumber: 'M-100',
        zoneName: 'حارة النصر',
        previousBalance: 14091,
        amountPaid: 5000,
        remainingBalance: 9091,
        collectorFullName: 'أحمد المحصل',
        printCount: 1,
      );

      final ReceiptData secondCopy = ReceiptData(
        stationName: original.stationName,
        stationPhone: original.stationPhone,
        localReceiptCode: original.localReceiptCode,
        collectedAtUtc: original.collectedAtUtc,
        subscriberName: original.subscriberName,
        meterNumber: original.meterNumber,
        zoneName: original.zoneName,
        previousBalance: original.previousBalance,
        amountPaid: original.amountPaid,
        remainingBalance: original.remainingBalance,
        collectorFullName: original.collectorFullName,
        printCount: 2,
      );

      expect(original.copyBadge, '[نسخة أصلية]');
      expect(secondCopy.copyBadge, '[نسخة مكررة - رقم 2]');
    });
  });
}
