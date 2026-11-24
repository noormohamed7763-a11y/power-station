using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Billing;

public readonly record struct AnomalyEvaluationResult(
    ReadingAnomalyType Type,
    decimal? BaselineAverage,
    string? ArabicNote);

public sealed class ConsumptionAnomalyDetector
{
    private const int MinimumHistoricalSamples = 2;
    private const decimal SpikeMultiplier = 2.0m;
    private const decimal SpikeMinimumAbsoluteDeltaKwh = 15.0m;
    private const decimal DropMinimumBaselineKwh = 20.0m;
    private const decimal DropRatioThreshold = 0.25m;

    public AnomalyEvaluationResult Evaluate(
        decimal consumption,
        IReadOnlyList<decimal> recentNormalConsumptions)
    {
        ArgumentNullException.ThrowIfNull(recentNormalConsumptions);

        if (recentNormalConsumptions.Count < MinimumHistoricalSamples)
        {
            return new AnomalyEvaluationResult(ReadingAnomalyType.None, null, null);
        }

        decimal sum = 0m;
        for (int i = 0; i < recentNormalConsumptions.Count; i++)
        {
            sum += recentNormalConsumptions[i];
        }

        decimal average = Math.Round(
            sum / recentNormalConsumptions.Count,
            2,
            MidpointRounding.AwayFromZero);

        if (average > 0m &&
            consumption >= average * SpikeMultiplier &&
            (consumption - average) >= SpikeMinimumAbsoluteDeltaKwh)
        {
            return new AnomalyEvaluationResult(
                ReadingAnomalyType.SharpSpike,
                average,
                $"ارتفاع حاد في الاستهلاك ({consumption:0.##} ك.و مقابل متوسط {average:0.##} ك.و).");
        }

        if (average >= DropMinimumBaselineKwh &&
            consumption <= average * DropRatioThreshold)
        {
            return new AnomalyEvaluationResult(
                ReadingAnomalyType.SuspiciousDrop,
                average,
                $"انخفاض حاد ومشبوه في الاستهلاك ({consumption:0.##} ك.و مقابل متوسط {average:0.##} ك.و) — يرجى فحص سلامة العداد.");
        }

        return new AnomalyEvaluationResult(ReadingAnomalyType.None, average, null);
    }
}
