extension YemeniCurrencyExtensions on int {
  /// Formats an exact integer Yemeni Rial amount with thousands separators (e.g. "14,500 ريال").
  /// Strictly NO floating-point math and NO rounding to 50/100 YER.
  String toYemeniRial() {
    final bool isNegative = this < 0;
    final String digits = abs().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      final int remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }

    final String prefix = isNegative ? '-' : '';
    return '$prefix${buffer.toString()} ريال';
  }
}
