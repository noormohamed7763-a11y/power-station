using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class Phase3FieldHardeningDomainTests
{
    private static readonly DateTime T0 = new(2026, 11, 24, 8, 0, 0, DateTimeKind.Utc);

    [Fact]
    public void UpdatePhone_WithChronologicallyNewerTimestamps_ShouldTrackPreviousPhoneAndEnforceLww()
    {
        var subscriber = Subscriber.Create(
            1L, 1L, 1L, 1, "أحمد قاسم", "احمد قاسم", "771111111", "M-100", 120m, T0);

        // 1. First update at T0 + 1h
        bool firstApplied = subscriber.UpdatePhone("772222222", T0.AddHours(1));
        firstApplied.Should().BeTrue();
        subscriber.Phone.Should().Be("772222222");
        subscriber.PreviousPhone.Should().Be("771111111");
        subscriber.PhoneUpdatedAtUtc.Should().Be(T0.AddHours(1));

        // 2. Stale offline update from T0 + 30m arrives later -> LWW rejects safely
        bool staleApplied = subscriber.UpdatePhone("773333333", T0.AddMinutes(30));
        staleApplied.Should().BeFalse();
        subscriber.Phone.Should().Be("772222222");
        subscriber.PreviousPhone.Should().Be("771111111");
        subscriber.PhoneUpdatedAtUtc.Should().Be(T0.AddHours(1));

        // 3. Equal timestamp -> LWW rejects safely
        bool equalApplied = subscriber.UpdatePhone("774444444", T0.AddHours(1));
        equalApplied.Should().BeFalse();

        // 4. Newer update at T0 + 2h -> shifts 772222222 into PreviousPhone
        bool newerApplied = subscriber.UpdatePhone("775555555", T0.AddHours(2), T0.AddHours(3));
        newerApplied.Should().BeTrue();
        subscriber.Phone.Should().Be("775555555");
        subscriber.PreviousPhone.Should().Be("772222222");
        subscriber.PhoneUpdatedAtUtc.Should().Be(T0.AddHours(2));
        subscriber.UpdatedAt.Should().Be(T0.AddHours(3));
    }

    [Fact]
    public void UpdatePhone_WithIdenticalPhone_ShouldReturnFalseWithoutMutatingPreviousPhone()
    {
        var subscriber = Subscriber.Create(
            1L, 1L, 1L, 1, "سعيد ناجي", "سعيد ناجي", "771000999", "M-200", 50m, T0);

        bool applied = subscriber.UpdatePhone("771000999", T0.AddHours(1));

        applied.Should().BeFalse();
        subscriber.PreviousPhone.Should().BeNull();
    }

    [Fact]
    public void ReplaceMeter_BurntAndRollover_ShouldUpdateMeterAndBaselineCorrectly()
    {
        var subscriber = Subscriber.Create(
            1L, 1L, 1L, 1, "خالد مقبل", "خالد مقبل", "777123456", "OLD-900", 9980m, T0);

        // 1. Rollover 9999 -> 0000 keeps same meter number when null/same and resets LastMeterReading to 0
        subscriber.ReplaceMeter(null, 0m, T0.AddHours(1));
        subscriber.MeterNumber.Should().Be("OLD-900");
        subscriber.LastMeterReading.Should().Be(0m);

        // Subsequent normal reading 45 succeeds cleanly (no ReadingLowerThanPrevious error)
        subscriber.UpdateLastMeterReading(45m, T0.AddHours(2));
        subscriber.LastMeterReading.Should().Be(45m);

        // 2. Burnt meter replacement updates MeterNumber and sets new initial reading
        subscriber.ReplaceMeter("NEW-500", 12.5m, T0.AddHours(3));
        subscriber.MeterNumber.Should().Be("NEW-500");
        subscriber.LastMeterReading.Should().Be(12.5m);
    }

    [Fact]
    public void PhoneHistoryAndMeterReplacement_ShouldEnforceMandatoryReasonsAndValidInputs()
    {
        Action missingPhoneReason = () => SubscriberPhoneHistory.Create(
            Guid.NewGuid(), 1L, 10L, "771111111", "772222222", 2L, "DEV-1", "   ", T0, T0);

        missingPhoneReason.Should().Throw<DomainException>()
            .Where(e => e.ErrorCode == DomainErrorCodes.PhoneChangeReasonRequired);

        Action burntWithoutNewMeter = () => MeterReplacement.Create(
            Guid.NewGuid(), 1L, 10L, "M-1", "", MeterReplacementType.BurntOrFaulty, 500m, 0m, 2L, "DEV-1", "عداد محترق", T0, T0);

        burntWithoutNewMeter.Should().Throw<DomainException>()
            .Where(e => e.ErrorCode == DomainErrorCodes.InvalidMeterReplacement);

        var rollover = MeterReplacement.Create(
            Guid.NewGuid(), 1L, 10L, "M-9999", null, MeterReplacementType.Rollover9999To0000, 9995m, 0m, 2L, "DEV-1", "اكتمال دورة العداد", T0, T0);

        rollover.NewMeterNumber.Should().Be("M-9999");
        rollover.NewMeterInitialReading.Should().Be(0m);
    }

    [Fact]
    public void MeterReading_FlagAnomaly_ShouldSetAnomalyTypeAndNotes()
    {
        var reading = MeterReading.Create(
            Guid.NewGuid(), 1L, 10L, 5L, 2L, "DEV-1", 100m, 250m, ReadingStatus.Normal, null, null, T0, T0);

        reading.AnomalyType.Should().Be(ReadingAnomalyType.None);

        reading.FlagAnomaly(ReadingAnomalyType.SharpSpike, "ارتفاع حاد في الاستهلاك.");

        reading.AnomalyType.Should().Be(ReadingAnomalyType.SharpSpike);
        reading.AnomalyNotes.Should().Be("ارتفاع حاد في الاستهلاك.");
    }
}
