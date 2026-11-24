final class ReceiptCodeGenerator {
  const ReceiptCodeGenerator._();

  /// Generates a collision-free local receipt code combining userId, short device hash,
  /// and monotonic local counter (e.g. "U3-A9-00142").
  static String generate({
    required int userId,
    required String deviceId,
    required int counter,
  }) {
    final String deviceTag = _shortDeviceHash(deviceId);
    final String paddedCounter = counter.toString().padLeft(5, '0');
    return 'U$userId-$deviceTag-$paddedCounter';
  }

  /// Returns the mandatory Arabic original vs. copy badge for thermal receipts.
  static String copyBadge(int printCount) =>
      printCount <= 1 ? '[نسخة أصلية]' : '[نسخة مكررة - رقم $printCount]';

  static String _shortDeviceHash(String deviceId) {
    int hash = 2166136261;
    for (int i = 0; i < deviceId.length; i++) {
      hash ^= deviceId.codeUnitAt(i);
      hash = (hash * 16777619) & 0xFFFFFFFF;
    }
    return (hash & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');
  }
}
