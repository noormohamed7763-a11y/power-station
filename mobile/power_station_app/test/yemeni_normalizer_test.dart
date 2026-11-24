import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/extensions/currency_extensions.dart';
import 'package:power_station_app/core/extensions/yemeni_string_extensions.dart';

void main() {
  group('YemeniStringExtensions (C# Parity)', () {
    test('normalizeDigits converts Eastern Arabic and Persian digits to ASCII', () {
      expect('٠١٢٣٤٥٦٧٨٩'.normalizeDigits(), '0123456789');
      expect('۰۱۲۳۴۵۶۷۸۹'.normalizeDigits(), '0123456789');
      expect('عداد رقم ٧٧١٢٣'.normalizeDigits(), 'عداد رقم 77123');
      expect(''.normalizeDigits(), '');
    });

    test('toYemeniPhone and isValidYemeniPhone handle all Yemeni formats', () {
      expect('+967 771-234-567'.toYemeniPhone(), '771234567');
      expect('+967 771-234-567'.isValidYemeniPhone, isTrue);

      expect('00967781234567'.toYemeniPhone(), '781234567');
      expect('00967781234567'.isValidYemeniPhone, isTrue);

      expect('967731234567'.toYemeniPhone(), '731234567');
      expect('967731234567'.isValidYemeniPhone, isTrue);

      expect('0711234567'.toYemeniPhone(), '711234567');
      expect('0711234567'.isValidYemeniPhone, isTrue);

      expect('٧٠١٢٣٤٥٦٧'.toYemeniPhone(), '701234567');
      expect('٧٠١٢٣٤٥٦٧'.isValidYemeniPhone, isTrue);

      expect('791234567'.isValidYemeniPhone, isFalse);
      expect('7712345'.isValidYemeniPhone, isFalse);
    });

    test('normalizeArabic strips diacritics, tatweel, unifies letters and collapses spaces', () {
      expect('أَحْمَدُ  إِبْرَاهِيمُ   آلُ طَهَ'.normalizeArabic(), 'احمد ابراهيم ال طه');
      expect('فاطمة مصطفى علي'.normalizeArabic(), 'فاطمه مصطفي علي');
      expect('مـــحـــمـــد   الأهـدل'.normalizeArabic(), 'محمد الاهدل');
      expect('   '.normalizeArabic(), '');
    });
  });

  group('YemeniCurrencyExtensions', () {
    test('toYemeniRial formats exact integers without rounding', () {
      expect(0.toYemeniRial(), '0 ريال');
      expect(14500.toYemeniRial(), '14,500 ريال');
      expect(14091.toYemeniRial(), '14,091 ريال');
      expect((-3173).toYemeniRial(), '-3,173 ريال');
      expect(1250000.toYemeniRial(), '1,250,000 ريال');
    });
  });
}
