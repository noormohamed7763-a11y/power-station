using FluentAssertions;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Domain.Tests;

public sealed class Phase4SmsAndStationTests
{
    private static readonly DateTime T0 = new(2026, 11, 24, 9, 0, 0, DateTimeKind.Utc);

    [Fact]
    public void SmsOutboxMessage_StateTransitions_AndPendingOnlyPhoneReroute_ShouldEnforceInvariants()
    {
        var msg = SmsOutboxMessage.Create(
            1L,
            10L,
            "771111222",
            "محطة النور: فاتورة الأسبوع 48 بقيمة 5,000 ريال.",
            SmsMessageType.WeeklyInvoice,
            SmsPriority.Normal,
            "inv:1",
            T0);

        msg.Status.Should().Be(SmsStatus.Pending);
        msg.AttemptCount.Should().Be(0);

        // Allowed while Pending
        msg.UpdateRecipientPhone("779999999");
        msg.RecipientPhone.Should().Be("779999999");

        // Claim -> AttemptCount = 1, Status = Claimed
        msg.Claim(T0.AddMinutes(1));
        msg.Status.Should().Be(SmsStatus.Claimed);
        msg.AttemptCount.Should().Be(1);

        // Rerouting AFTER Claimed must throw DomainException
        Action rerouteAfterClaim = () => msg.UpdateRecipientPhone("773333444");
        rerouteAfterClaim.Should().Throw<DomainException>()
            .Where(e => e.ErrorCode == DomainErrorCodes.SmsInvalidStateTransition);

        // Fail -> ResetToPending -> Claim again -> MarkSent
        msg.MarkFailed("انقطاع تغطية الشريحة", T0.AddMinutes(2));
        msg.Status.Should().Be(SmsStatus.Failed);
        msg.LastError.Should().Be("انقطاع تغطية الشريحة");

        msg.ResetToPending();
        msg.Status.Should().Be(SmsStatus.Pending);
        msg.ClaimedAtUtc.Should().BeNull();

        msg.Claim(T0.AddMinutes(5));
        msg.AttemptCount.Should().Be(2);

        msg.MarkSent(T0.AddMinutes(6));
        msg.Status.Should().Be(SmsStatus.Sent);
        msg.SentAtUtc.Should().Be(T0.AddMinutes(6));
        msg.LastError.Should().BeNull();

        // Sent message cannot be reset or re-claimed
        Action resetAfterSent = () => msg.ResetToPending();
        resetAfterSent.Should().Throw<DomainException>();
    }

    [Fact]
    public void Station_RecordSmsFailure_ShouldAutoPauseOnExactlyFifthConsecutiveFailure_AndResetOnSuccessOrResume()
    {
        var station = Station.Create(
            "محطة النور",
            "777000100",
            "صنعاء",
            450L,
            500L,
            1_500L,
            30_000L,
            3,
            null,
            null,
            T0.AddYears(1),
            T0);

        station.IsSmsEnabled.Should().BeFalse();
        station.SendPhoneChangeAlertToOldNumber.Should().BeTrue();
        station.IsSmsGatewayPaused.Should().BeFalse();

        station.ConfigureSmsSettings(isSmsEnabled: true, sendPhoneChangeAlertToOldNumber: true);

        // Failures 1..4 do NOT pause gateway
        for (int i = 1; i <= 4; i++)
        {
            station.RecordSmsFailure(T0.AddMinutes(i));
            station.ConsecutiveSmsFailures.Should().Be(i);
            station.IsSmsGatewayPaused.Should().BeFalse();
        }

        // 5th consecutive failure triggers auto-pause!
        station.RecordSmsFailure(T0.AddMinutes(5));
        station.ConsecutiveSmsFailures.Should().Be(5);
        station.IsSmsGatewayPaused.Should().BeTrue();

        // Admin resume clears pause and resets failure counter
        station.ResumeSmsGateway();
        station.IsSmsGatewayPaused.Should().BeFalse();
        station.ConsecutiveSmsFailures.Should().Be(0);

        // Partial failures followed by 1 success resets counter back to 0
        station.RecordSmsFailure(T0.AddMinutes(10));
        station.RecordSmsFailure(T0.AddMinutes(11));
        station.ConsecutiveSmsFailures.Should().Be(2);

        station.RecordSmsSuccess(T0.AddMinutes(12));
        station.ConsecutiveSmsFailures.Should().Be(0);
        station.IsSmsGatewayPaused.Should().BeFalse();
        station.LastSmsGatewayHeartbeatUtc.Should().Be(T0.AddMinutes(12));
    }
}
