import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/tariff/local_anomaly_detector.dart';

void main() {
  const LocalAnomalyDetector detector = LocalAnomalyDetector();

  group('LocalAnomalyDetector (100% Backend Parity)', () {
    test('returns none when fewer than 2 historical normal readings exist', () {
      expect(
        detector.evaluate(consumption: 150, recentNormalConsumptions: const <double>[]).type,
        ReadingAnomalyType.none,
      );
      expect(
        detector.evaluate(consumption: 150, recentNormalConsumptions: const <double>[30]).type,
        ReadingAnomalyType.none,
      );
    });

    test('flags sharpSpike when consumption >= 2x baseline and delta >= 15 kWh', () {
      final LocalAnomalyEvaluation result = detector.evaluate(
        consumption: 50,
        recentNormalConsumptions: const <double>[20, 24, 22, 22],
      );

      expect(result.type, ReadingAnomalyType.sharpSpike);
      expect(result.baselineAverage, 22.0);
      expect(result.hasAnomaly, isTrue);
      expect(result.arabicWarning, contains('ارتفاع حاد'));
    });

    test('does not false-positive as spike when delta is below 15 kWh', () {
      // Baseline = 5.0 kWh; 12.0 kWh is 2.4x, but delta is 7.0 kWh (< 15.0)
      final LocalAnomalyEvaluation result = detector.evaluate(
        consumption: 12,
        recentNormalConsumptions: const <double>[4, 6, 5],
      );

      expect(result.type, ReadingAnomalyType.none);
      expect(result.baselineAverage, 5.0);
      expect(result.hasAnomaly, isFalse);
    });

    test('flags suspiciousDrop when baseline >= 20 kWh and consumption <= 25% of baseline', () {
      final LocalAnomalyEvaluation result = detector.evaluate(
        consumption: 8,
        recentNormalConsumptions: const <double>[38, 42, 40, 40],
      );

      expect(result.type, ReadingAnomalyType.suspiciousDrop);
      expect(result.baselineAverage, 40.0);
      expect(result.hasAnomaly, isTrue);
      expect(result.arabicWarning, contains('انخفاض حاد'));
    });

    test('returns none with computed baseline for normal consumption range', () {
      final LocalAnomalyEvaluation result = detector.evaluate(
        consumption: 33,
        recentNormalConsumptions: const <double>[30, 32, 28, 30],
      );

      expect(result.type, ReadingAnomalyType.none);
      expect(result.baselineAverage, 30.0);
      expect(result.arabicWarning, isNull);
    });
  });
}
