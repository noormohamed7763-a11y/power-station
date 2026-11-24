import '../utils/receipt_code_generator.dart';

enum ThermalPaperWidth {
  mm58(384, '58mm'),
  mm80(576, '80mm');

  const ThermalPaperWidth(this.pixelWidth, this.label);

  final int pixelWidth;
  final String label;

  int get bytesPerRow => pixelWidth ~/ 8;
}

/// Complete receipt payload matching AGENTS.md Section 10.2 mandatory fields.
final class ReceiptData {
  const ReceiptData({
    required this.stationName,
    required this.stationPhone,
    required this.localReceiptCode,
    required this.collectedAtUtc,
    required this.subscriberName,
    required this.meterNumber,
    required this.zoneName,
    required this.previousBalance,
    required this.amountPaid,
    required this.remainingBalance,
    required this.collectorFullName,
    required this.printCount,
    this.previousReading,
    this.currentReading,
    this.consumption,
    this.isOfflineStale = false,
  });

  final String stationName;
  final String stationPhone;
  final String localReceiptCode;
  final DateTime collectedAtUtc;
  final String subscriberName;
  final String meterNumber;
  final String zoneName;
  final double? previousReading;
  final double? currentReading;
  final double? consumption;
  final int previousBalance;
  final int amountPaid;
  final int remainingBalance;
  final String collectorFullName;
  final int printCount;

  /// True when device has been offline > 1 hour; renders subtle Arabic disclaimer.
  final bool isOfflineStale;

  String get copyBadge => ReceiptCodeGenerator.copyBadge(printCount);

  bool get hasReadingSnapshot =>
      previousReading != null && currentReading != null && consumption != null;
}
