import 'dart:typed_data';

import 'receipt_data.dart';

/// Pure Dart monochrome 1-bit bitmap container.
final class MonochromeBitmap {
  MonochromeBitmap({
    required this.width,
    required this.height,
    required this.packedBytes,
  }) {
    if (width <= 0 || width % 8 != 0) {
      throw ArgumentError.value(width, 'width', 'Width must be a positive multiple of 8.');
    }
    if (height <= 0) {
      throw ArgumentError.value(height, 'height', 'Height must be positive.');
    }
    final int expectedBytes = (width ~/ 8) * height;
    if (packedBytes.length != expectedBytes) {
      throw ArgumentError.value(
        packedBytes.length,
        'packedBytes',
        'Expected $expectedBytes bytes for ${width}x$height 1-bit bitmap.',
      );
    }
  }

  final int width;
  final int height;
  final Uint8List packedBytes;

  int get bytesPerRow => width ~/ 8;
}

/// Pure Dart ESC/POS raster bit-image encoder (`ESC @` + `GS v 0` + feed + optional cut).
/// Guarantees Arabic receipts are NEVER sent as raw UTF-8 text to ESC/POS printers.
final class EscPosRasterEncoder {
  const EscPosRasterEncoder._();

  /// Converts RGBA pixel buffer (4 bytes per pixel) into a packed 1-bit monochrome bitmap
  /// where black pixels (< threshold luminance) become bit `1` and white pixels become bit `0`.
  static MonochromeBitmap packRgbaTo1Bit({
    required Uint8List rgbaBytes,
    required int width,
    required int height,
    int luminanceThreshold = 160,
  }) {
    if (width <= 0 || width % 8 != 0) {
      throw ArgumentError.value(width, 'width', 'Width must be a positive multiple of 8.');
    }
    final int bytesPerRow = width ~/ 8;
    final Uint8List packed = Uint8List(bytesPerRow * height);

    for (int y = 0; y < height; y++) {
      for (int xByte = 0; xByte < bytesPerRow; xByte++) {
        int byteVal = 0;
        for (int bit = 0; bit < 8; bit++) {
          final int x = (xByte * 8) + bit;
          final int idx = ((y * width) + x) * 4;
          final int r = rgbaBytes[idx];
          final int g = rgbaBytes[idx + 1];
          final int b = rgbaBytes[idx + 2];
          final int a = rgbaBytes[idx + 3];

          // Composite over white background if transparent
          final int effectiveLum = a < 128 ? 255 : ((r * 299) + (g * 587) + (b * 114)) ~/ 1000;
          if (effectiveLum < luminanceThreshold) {
            byteVal |= 1 << (7 - bit);
          }
        }
        packed[(y * bytesPerRow) + xByte] = byteVal;
      }
    }

    return MonochromeBitmap(width: width, height: height, packedBytes: packed);
  }

  /// Encodes a 1-bit monochrome bitmap into standard ESC/POS raster commands:
  /// - `ESC @` (0x1B 0x40): Printer hardware reset/init
  /// - `GS v 0 m xL xH yL yH [data]` (0x1D 0x76 0x30 0x00 ...): Normal-density raster image
  /// - Feed lines (`ESC d n`)
  /// - Optional partial paper cut (`GS V 66 0`)
  static Uint8List encode(
    MonochromeBitmap bitmap, {
    int feedLines = 4,
    bool cutPaper = true,
  }) {
    final int xL = bitmap.bytesPerRow & 0xFF;
    final int xH = (bitmap.bytesPerRow >> 8) & 0xFF;
    final int yL = bitmap.height & 0xFF;
    final int yH = (bitmap.height >> 8) & 0xFF;

    final BytesBuilder builder = BytesBuilder(copy: false)
      // ESC @ (Initialize printer)
      ..add(const <int>[0x1B, 0x40])
      // GS v 0 m xL xH yL yH (Raster bit image, mode 0 = normal)
      ..add(<int>[0x1D, 0x76, 0x30, 0x00, xL, xH, yL, yH])
      ..add(bitmap.packedBytes)
      // ESC d n (Feed n lines)
      ..add(<int>[0x1B, 0x64, feedLines.clamp(0, 20)]);

    if (cutPaper) {
      // GS V 66 0 (Partial cut)
      builder.add(const <int>[0x1D, 0x56, 0x42, 0x00]);
    }

    return builder.toBytes();
  }

  static int expectedBytesPerRow(ThermalPaperWidth paperWidth) => paperWidth.bytesPerRow;
}
