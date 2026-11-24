extension YemeniStringExtensions on String {
  /// Converts Eastern Arabic (٠-٩) and Persian (۰-۹) digits to ASCII (0-9).
  String normalizeDigits() {
    if (isEmpty) {
      return '';
    }

    final buffer = StringBuffer();
    for (int i = 0; i < length; i++) {
      final int unit = codeUnitAt(i);
      if (unit >= 0x0660 && unit <= 0x0669) {
        buffer.writeCharCode(0x30 + (unit - 0x0660));
      } else if (unit >= 0x06F0 && unit <= 0x06F9) {
        buffer.writeCharCode(0x30 + (unit - 0x06F0));
      } else {
        buffer.writeCharCode(unit);
      }
    }
    return buffer.toString();
  }

  /// Strips non-digits, +967/00967/967 country prefixes, and leading 07 -> canonical 9-digit Yemeni phone.
  String toYemeniPhone() {
    if (trim().isEmpty) {
      return '';
    }

    final ascii = normalizeDigits();
    final digitsBuffer = StringBuffer();
    for (int i = 0; i < ascii.length; i++) {
      final int unit = ascii.codeUnitAt(i);
      if (unit >= 0x30 && unit <= 0x39) {
        digitsBuffer.writeCharCode(unit);
      }
    }

    var phone = digitsBuffer.toString();

    if (phone.startsWith('00967') && phone.length > 5) {
      phone = phone.substring(5);
    } else if (phone.startsWith('967') && phone.length >= 12) {
      phone = phone.substring(3);
    }

    if (phone.length == 10 && phone.startsWith('07')) {
      phone = phone.substring(1);
    }

    return phone;
  }

  /// Validates canonical 9-digit Yemeni mobile number (77, 78, 73, 71, 70).
  bool get isValidYemeniPhone {
    final normalized = toYemeniPhone();
    if (normalized.length != 9) {
      return false;
    }

    return switch (normalized.substring(0, 2)) {
      '77' || '78' || '73' || '71' || '70' => true,
      _ => false,
    };
  }

  /// Strips Arabic diacritics (\u064B-\u065F, \u0670) and tatweel (\u0640),
  /// maps أ/إ/آ -> ا, ة -> ه, ى -> ي, normalizes digits, and collapses spaces.
  String normalizeArabic() {
    if (trim().isEmpty) {
      return '';
    }

    final ascii = normalizeDigits();
    final buffer = StringBuffer();
    var previousWasSpace = true;

    for (int i = 0; i < ascii.length; i++) {
      final int unit = ascii.codeUnitAt(i);

      // Strip diacritics and tatweel
      if ((unit >= 0x064B && unit <= 0x065F) || unit == 0x0670 || unit == 0x0640) {
        continue;
      }

      final String ch = ascii[i];
      if (ch.trim().isEmpty) {
        if (!previousWasSpace) {
          buffer.write(' ');
          previousWasSpace = true;
        }
        continue;
      }

      final String mapped = switch (ch) {
        'أ' || 'إ' || 'آ' => 'ا',
        'ة' => 'ه',
        'ى' => 'ي',
        _ => ch,
      };

      buffer.write(mapped);
      previousWasSpace = false;
    }

    return buffer.toString().trim();
  }
}
