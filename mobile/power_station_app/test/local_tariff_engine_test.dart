import 'package:flutter_test/flutter_test.dart';
import 'package:power_station_app/core/constants/domain_enums.dart';
import 'package:power_station_app/core/tariff/local_tariff_engine.dart';

void main() {
  const engine = LocalTariffEngine();

  group('LocalTariffEngine (Backend Parity)', () {
    test('standardUnifiedKwh calculates exact integer YER with NO rounding', () {
      const plan = LocalTariffPlan(
        id: 1,
        name: 'التعرفة الموحدة',
        planType: SubscriptionPlanType.standardUnifiedKwh,
        weeklyFixedFee: 500,
        minimumCharge: 1500,
      );

      // 31.1 kWh * 437 = 13,590.7 -> 13,591 + 500 = 14,091 exact YER (NO rounding to 14,100)
      final result = engine.calculate(
        const LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 437,
          consumption: 31.1,
          readingStatus: ReadingStatus.normal,
        ),
      );

      expect(result.appliedUnitPrice, 437);
      expect(result.consumptionAmount, 13591);
      expect(result.fixedFees, 500);
      expect(result.totalInvoiceAmount, 14091);
    });

    test('standardUnifiedKwh enforces minimum charge on low normal consumption', () {
      const plan = LocalTariffPlan(
        id: 1,
        name: 'التعرفة الموحدة',
        planType: SubscriptionPlanType.standardUnifiedKwh,
        weeklyFixedFee: 500,
        minimumCharge: 1500,
      );

      final result = engine.calculate(
        const LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 450,
          consumption: 1.0,
          readingStatus: ReadingStatus.normal,
        ),
      );

      expect(result.totalInvoiceAmount, 1500);
    });

    test('closedHouse charges weekly fixed fee only without minimum charge penalty', () {
      const plan = LocalTariffPlan(
        id: 1,
        name: 'التعرفة الموحدة',
        planType: SubscriptionPlanType.standardUnifiedKwh,
        weeklyFixedFee: 500,
        minimumCharge: 1500,
      );

      final result = engine.calculate(
        const LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 450,
          consumption: 0,
          readingStatus: ReadingStatus.closedHouse,
        ),
      );

      expect(result.consumptionAmount, 0);
      expect(result.fixedFees, 500);
      expect(result.totalInvoiceAmount, 500);
    });

    test('faultyMeter estimates average of last 4 normal readings', () {
      final double estimated = LocalTariffEngine.estimateFaultyConsumption(
        const <double>[10.0, 12.0, 14.0, 14.0, 99.0],
      );
      expect(estimated, 12.5);

      const plan = LocalTariffPlan(
        id: 1,
        name: 'التعرفة الموحدة',
        planType: SubscriptionPlanType.standardUnifiedKwh,
        weeklyFixedFee: 500,
        minimumCharge: 1500,
      );

      final result = engine.calculate(
        LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 400,
          consumption: estimated,
          readingStatus: ReadingStatus.faultyMeter,
        ),
      );

      expect(result.consumptionAmount, 5000);
      expect(result.totalInvoiceAmount, 5500);
    });

    test('fixedFlatRate bills exact weekly amount regardless of kWh', () {
      const plan = LocalTariffPlan(
        id: 2,
        name: 'مقطوعية 2 أمبير',
        planType: SubscriptionPlanType.fixedFlatRate,
        fixedWeeklyAmount: 4750,
      );

      final result = engine.calculate(
        const LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 500,
          consumption: 80.0,
          readingStatus: ReadingStatus.normal,
        ),
      );

      expect(result.appliedUnitPrice, 0);
      expect(result.fixedFees, 4750);
      expect(result.totalInvoiceAmount, 4750);
    });

    test('customKwhRate uses plan custom price instead of cycle price', () {
      const plan = LocalTariffPlan(
        id: 3,
        name: 'ورش',
        planType: SubscriptionPlanType.customKwhRate,
        customKwhPrice: 385,
        weeklyFixedFee: 1000,
        minimumCharge: 2000,
      );

      final result = engine.calculate(
        const LocalTariffInput(
          plan: plan,
          cycleLockedKwhPrice: 500,
          consumption: 10.0,
          readingStatus: ReadingStatus.normal,
        ),
      );

      expect(result.appliedUnitPrice, 385);
      expect(result.totalInvoiceAmount, 4850);
    });

    test('exemptOrSubsidized supports both full exemption and weekly discount', () {
      const exempt = LocalTariffPlan(
        id: 4,
        name: 'مسجد',
        planType: SubscriptionPlanType.exemptOrSubsidized,
        discountAmount: 0,
        weeklyFixedFee: 0,
      );

      const subsidized = LocalTariffPlan(
        id: 5,
        name: 'حالة إنسانية',
        planType: SubscriptionPlanType.exemptOrSubsidized,
        discountAmount: 3000,
        weeklyFixedFee: 500,
      );

      final exemptRes = engine.calculate(
        const LocalTariffInput(
          plan: exempt,
          cycleLockedKwhPrice: 450,
          consumption: 50.0,
          readingStatus: ReadingStatus.normal,
        ),
      );
      expect(exemptRes.totalInvoiceAmount, 0);

      final subRes = engine.calculate(
        const LocalTariffInput(
          plan: subsidized,
          cycleLockedKwhPrice: 450,
          consumption: 10.0,
          readingStatus: ReadingStatus.normal,
        ),
      );
      expect(subRes.totalInvoiceAmount, 2000);
    });
  });
}
