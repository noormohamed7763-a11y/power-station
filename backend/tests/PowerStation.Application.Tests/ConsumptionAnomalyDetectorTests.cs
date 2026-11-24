using FluentAssertions;
using PowerStation.Application.Features.Billing;
using PowerStation.Domain.Enums;

namespace PowerStation.Application.Tests;

public sealed class ConsumptionAnomalyDetectorTests
{
    private readonly ConsumptionAnomalyDetector _detector = new();

    [Fact]
    public void Evaluate_WithFewerThanTwoPriorReadings_ShouldReturnNone()
    {
        _detector.Evaluate(120m, []).Type.Should().Be(ReadingAnomalyType.None);
        _detector.Evaluate(120m, [25m]).Type.Should().Be(ReadingAnomalyType.None);
    }

    [Fact]
    public void Evaluate_WhenConsumptionIsAtLeastDoubleAnd15KwhAboveBaseline_ShouldFlagSharpSpike()
    {
        // Baseline avg = (20 + 24 + 22 + 22) / 4 = 22 kWh; current = 50 kWh (>= 44 and delta 28 >= 15)
        var result = _detector.Evaluate(50m, [20m, 24m, 22m, 22m]);

        result.Type.Should().Be(ReadingAnomalyType.SharpSpike);
        result.BaselineAverage.Should().Be(22m);
        result.ArabicNote.Should().NotBeNullOrWhiteSpace();
    }

    [Fact]
    public void Evaluate_WhenDoubleTinyBaselineBelow15KwhAbsoluteDelta_ShouldNotFalsePositive()
    {
        // Baseline avg = 5 kWh; current = 12 kWh (2.4x, but delta is only 7 kWh < 15 kWh)
        var result = _detector.Evaluate(12m, [4m, 6m, 5m]);

        result.Type.Should().Be(ReadingAnomalyType.None);
        result.BaselineAverage.Should().Be(5m);
    }

    [Fact]
    public void Evaluate_WhenBaselineAtLeast20KwhAndConsumptionDropsToQuarterOrLess_ShouldFlagSuspiciousDrop()
    {
        // Baseline avg = 40 kWh; current = 8 kWh (<= 10 kWh = 25% of 40)
        var result = _detector.Evaluate(8m, [38m, 42m, 40m, 40m]);

        result.Type.Should().Be(ReadingAnomalyType.SuspiciousDrop);
        result.BaselineAverage.Should().Be(40m);
        result.ArabicNote.Should().Contain("انخفاض");
    }

    [Fact]
    public void Evaluate_NormalHealthyReading_ShouldReturnNone()
    {
        var result = _detector.Evaluate(34m, [30m, 32m, 28m, 30m]);

        result.Type.Should().Be(ReadingAnomalyType.None);
        result.BaselineAverage.Should().Be(30m);
        result.ArabicNote.Should().BeNull();
    }
}
