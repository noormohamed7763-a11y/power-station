using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class MeterReadingTests
{
    private static readonly DateTime NowUtc = new(2026, 11, 24, 10, 0, 0, DateTimeKind.Utc);

    [Fact]
    public void NormalReading_ShouldCalculateExactConsumption()
    {
        var reading = MeterReading.Create(
            clientUuid: Guid.NewGuid(),
            stationId: 1,
            subscriberId: 10,
            billingCycleId: 5,
            readByUserId: 3,
            deviceId: "ANDROID-DEV-01",
            previousReading: 150.25m,
            currentReading: 182.75m,
            readingStatus: ReadingStatus.Normal,
            estimatedConsumption: null,
            notes: null,
            readAtUtc: NowUtc,
            syncedAtUtc: NowUtc.AddMinutes(1));

        reading.Consumption.Should().Be(32.50m);
        reading.CurrentReading.Should().Be(182.75m);
        reading.ReadingStatus.Should().Be(ReadingStatus.Normal);
    }

    [Fact]
    public void NormalReading_ShouldRejectCurrentReadingLowerThanPrevious()
    {
        var act = () => MeterReading.Create(
            clientUuid: Guid.NewGuid(),
            stationId: 1,
            subscriberId: 10,
            billingCycleId: 5,
            readByUserId: 3,
            deviceId: "ANDROID-DEV-01",
            previousReading: 200m,
            currentReading: 199.9m,
            readingStatus: ReadingStatus.Normal,
            estimatedConsumption: null,
            notes: null,
            readAtUtc: NowUtc,
            syncedAtUtc: NowUtc.AddMinutes(1));

        act.Should().Throw<DomainException>()
            .Which.ErrorCode.Should().Be(DomainErrorCodes.ReadingLowerThanPrevious);
    }

    [Fact]
    public void ClosedHouseReading_ShouldPreservePreviousReadingAndSetZeroConsumption()
    {
        var reading = MeterReading.Create(
            clientUuid: Guid.NewGuid(),
            stationId: 1,
            subscriberId: 10,
            billingCycleId: 5,
            readByUserId: 3,
            deviceId: "ANDROID-DEV-01",
            previousReading: 340m,
            currentReading: 0m,
            readingStatus: ReadingStatus.ClosedHouse,
            estimatedConsumption: null,
            notes: "البيت مغلق",
            readAtUtc: NowUtc,
            syncedAtUtc: NowUtc.AddMinutes(1));

        reading.CurrentReading.Should().Be(340m);
        reading.Consumption.Should().Be(0m);
        reading.ReadingStatus.Should().Be(ReadingStatus.ClosedHouse);
    }

    [Fact]
    public void FaultyMeterReading_ShouldUseEstimatedConsumptionAndPreservePreviousReading()
    {
        var reading = MeterReading.Create(
            clientUuid: Guid.NewGuid(),
            stationId: 1,
            subscriberId: 10,
            billingCycleId: 5,
            readByUserId: 3,
            deviceId: "ANDROID-DEV-01",
            previousReading: 500m,
            currentReading: 500m,
            readingStatus: ReadingStatus.FaultyMeter,
            estimatedConsumption: 24.5m,
            notes: "عداد متوقف - تقدير متوسط آخر 4 قراءات",
            readAtUtc: NowUtc,
            syncedAtUtc: NowUtc.AddMinutes(1));

        reading.CurrentReading.Should().Be(500m);
        reading.Consumption.Should().Be(24.5m);
        reading.ReadingStatus.Should().Be(ReadingStatus.FaultyMeter);
    }
}
