import '../constants/domain_enums.dart';

final class LocalAnomalyEvaluation {
  const LocalAnomalyEvaluation({
    required this.type,
    this.baselineAverage,
    this.arabicWarning,
  });

  final ReadingAnomalyType type;
  final double? baselineAverage;
  final String? arabicWarning;

  bool get hasAnomaly => type != ReadingAnomalyType.none;
}

/// Deterministic offline statistical consumption anomaly detector with 100% parity
/// with backend `ConsumptionAnomalyDetector.cs`.
final class LocalAnomalyDetector {
  const LocalAnomalyDetector();

  static const int minimumHistoricalSamples = 2;
  static const double spikeMultiplier = 2.0;
  static const double spikeMinimumAbsoluteDeltaKwh = 15.0;
  static const double dropMinimumBaselineKwh = 20.0;
  static const double dropRatioThreshold = 0.25;

  LocalAnomalyEvaluation evaluate({
    required double consumption,
    required List<double> recentNormalConsumptions,
  }) {
    if (recentNormalConsumptions.length < minimumHistoricalSamples) {
      return const LocalAnomalyEvaluation(type: ReadingAnomalyType.none);
    }

    double sum = 0;
    for (final double value in recentNormalConsumptions) {
      sum += value;
    }

    final double average = _roundAwayFromZero2(sum / recentNormalConsumptions.length);

    if (average > 0 &&
        consumption >= average * spikeMultiplier &&
        (consumption - average) >= spikeMinimumAbsoluteDeltaKwh) {
      return LocalAnomalyEvaluation(
        type: ReadingAnomalyType.sharpSpike,
        baselineAverage: average,
        arabicWarning:
            'تنبيه ارتفاع حاد في الاستهلاك (${_formatKwh(consumption)} ك.و مقابل متوسط ${_formatKwh(average)} ك.و) — يرجى التأكد من صحة قراءة العداد قبل الحفظ.',
      );
    }

    if (average >= dropMinimumBaselineKwh &&
        consumption <= average * dropRatioThreshold) {
      return LocalAnomalyEvaluation(
        type: ReadingAnomalyType.suspiciousDrop,
        baselineAverage: average,
        arabicWarning:
            'تنبيه انخفاض حاد ومشبوه في الاستهلاك (${_formatKwh(consumption)} ك.و مقابل متوسط ${_formatKwh(average)} ك.و) — يرجى فحص سلامة العداد والتأكد من القراءة.',
      );
    }

    return LocalAnomalyEvaluation(
      type: ReadingAnomalyType.none,
      baselineAverage: average,
    );
  }

  static double _roundAwayFromZero2(double value) {
    final double scaled = value * 100.0;
    final int rounded = scaled >= 0 ? (scaled + 0.5).floor() : (scaled - 0.5).ceil();
    return rounded / 100.0;
  }

  static String _formatKwh(double value) {
    final String fixed = value.toStringAsFixed(2);
    if (fixed.endsWith('.00')) {
      return fixed.substring(0, fixed.length - 3);
    }
    if (fixed.endsWith('0')) {
      return fixed.substring(0, fixed.length - 1);
    }
    return fixed;
  }
}
