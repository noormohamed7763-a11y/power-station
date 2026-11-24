import '../constants/domain_enums.dart';

final class LocalTariffPlan {
  const LocalTariffPlan({
    required this.id,
    required this.name,
    required this.planType,
    this.customKwhPrice,
    this.fixedWeeklyAmount,
    this.weeklyFixedFee = 0,
    this.minimumCharge = 0,
    this.discountAmount = 0,
  });

  final int id;
  final String name;
  final SubscriptionPlanType planType;
  final int? customKwhPrice;
  final int? fixedWeeklyAmount;
  final int weeklyFixedFee;
  final int minimumCharge;
  final int discountAmount;
}

final class LocalTariffInput {
  const LocalTariffInput({
    required this.plan,
    required this.cycleLockedKwhPrice,
    required this.consumption,
    required this.readingStatus,
  });

  final LocalTariffPlan plan;
  final int cycleLockedKwhPrice;
  final double consumption;
  final ReadingStatus readingStatus;
}

final class LocalTariffResult {
  const LocalTariffResult({
    required this.appliedUnitPrice,
    required this.consumptionAmount,
    required this.fixedFees,
    required this.totalInvoiceAmount,
  });

  final int appliedUnitPrice;
  final int consumptionAmount;
  final int fixedFees;
  final int totalInvoiceAmount;
}

/// Deterministic offline tariff engine with 100% mathematical parity with
/// backend `PowerStation.Application.Tariffs`. Strictly NO rounding to 50 or 100 YER.
final class LocalTariffEngine {
  const LocalTariffEngine();

  LocalTariffResult calculate(LocalTariffInput input) => switch (input.plan.planType) {
        SubscriptionPlanType.standardUnifiedKwh => _calculateKwhPlan(
            unitPrice: input.cycleLockedKwhPrice,
            plan: input.plan,
            consumption: input.consumption,
            readingStatus: input.readingStatus,
          ),
        SubscriptionPlanType.fixedFlatRate => LocalTariffResult(
            appliedUnitPrice: 0,
            consumptionAmount: 0,
            fixedFees: input.plan.fixedWeeklyAmount ?? 0,
            totalInvoiceAmount: input.plan.fixedWeeklyAmount ?? 0,
          ),
        SubscriptionPlanType.customKwhRate => _calculateKwhPlan(
            unitPrice: input.plan.customKwhPrice ?? input.cycleLockedKwhPrice,
            plan: input.plan,
            consumption: input.consumption,
            readingStatus: input.readingStatus,
          ),
        SubscriptionPlanType.exemptOrSubsidized => _calculateExemptOrSubsidized(input),
      };

  LocalTariffResult _calculateKwhPlan({
    required int unitPrice,
    required LocalTariffPlan plan,
    required double consumption,
    required ReadingStatus readingStatus,
  }) {
    final int fixedFees = plan.weeklyFixedFee;

    if (readingStatus == ReadingStatus.closedHouse) {
      return LocalTariffResult(
        appliedUnitPrice: unitPrice,
        consumptionAmount: 0,
        fixedFees: fixedFees,
        totalInvoiceAmount: fixedFees,
      );
    }

    final int consumptionAmount = toExactYer(consumption, unitPrice);
    final int rawTotal = consumptionAmount + fixedFees;
    final int total = rawTotal < plan.minimumCharge ? plan.minimumCharge : rawTotal;

    return LocalTariffResult(
      appliedUnitPrice: unitPrice,
      consumptionAmount: consumptionAmount,
      fixedFees: fixedFees,
      totalInvoiceAmount: total,
    );
  }

  LocalTariffResult _calculateExemptOrSubsidized(LocalTariffInput input) {
    final int fixedFees = input.plan.weeklyFixedFee;

    if (input.plan.discountAmount == 0) {
      return LocalTariffResult(
        appliedUnitPrice: 0,
        consumptionAmount: 0,
        fixedFees: fixedFees,
        totalInvoiceAmount: fixedFees,
      );
    }

    final int unitPrice = input.cycleLockedKwhPrice;
    final int consumptionAmount = input.readingStatus == ReadingStatus.closedHouse
        ? 0
        : toExactYer(input.consumption, unitPrice);

    final int subtotal = consumptionAmount + fixedFees;
    final int total = subtotal > input.plan.discountAmount
        ? subtotal - input.plan.discountAmount
        : 0;

    return LocalTariffResult(
      appliedUnitPrice: unitPrice,
      consumptionAmount: consumptionAmount,
      fixedFees: fixedFees,
      totalInvoiceAmount: total,
    );
  }

  /// Exact integer Yemeni Rial calculation matching C# `MidpointRounding.AwayFromZero`
  /// on `decimal(12,2)` kWh consumption without binary float drift.
  static int toExactYer(double consumption, int unitPrice) {
    if (consumption <= 0 || unitPrice <= 0) {
      return 0;
    }

    final int consumptionHundredths = (consumption * 100).round();
    return ((consumptionHundredths * unitPrice) + 50) ~/ 100;
  }

  /// Computes average of up to 4 recent normal readings for `ReadingStatus.faultyMeter`.
  static double estimateFaultyConsumption(List<double> recentNormalConsumptions) {
    if (recentNormalConsumptions.isEmpty) {
      return 0;
    }
    final int takeCount = recentNormalConsumptions.length > 4 ? 4 : recentNormalConsumptions.length;
    double sum = 0;
    for (int i = 0; i < takeCount; i++) {
      sum += recentNormalConsumptions[i];
    }
    return double.parse((sum / takeCount).toStringAsFixed(2));
  }
}
