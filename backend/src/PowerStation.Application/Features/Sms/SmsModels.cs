using PowerStation.Domain.Enums;

namespace PowerStation.Application.Features.Sms;

public sealed record ClaimSmsBatchCommand(int MaxBatchSize = 5);

public sealed record ClaimedSmsDto(
    long Id,
    string RecipientPhone,
    string MessageBody,
    SmsMessageType MessageType,
    SmsPriority Priority,
    int AttemptCount,
    DateTime CreatedAtUtc);

public sealed record ClaimSmsBatchResultDto(
    bool IsGatewayPaused,
    IReadOnlyList<ClaimedSmsDto> Messages);

public sealed record GatewayPingResultDto(
    long StationId,
    string StationName,
    bool IsSmsEnabled,
    bool IsGatewayPaused);

public sealed record AcknowledgeSmsCommand(
    long MessageId,
    bool Sent,
    string? ErrorMessage = null);

public sealed record UpdateSmsSettingsCommand(
    bool IsSmsEnabled,
    bool SendPhoneChangeAlertToOldNumber);

public sealed record RotateSmsGatewayKeyResultDto(
    string PlaintextApiKey,
    DateTime GeneratedAtUtc);

public sealed record SmsStatusSummaryDto(
    bool IsSmsEnabled,
    bool SendPhoneChangeAlertToOldNumber,
    bool HasGatewayApiKey,
    bool IsGatewayPaused,
    int ConsecutiveFailures,
    int PendingCount,
    int ClaimedCount,
    int FailedCount,
    int SentTodayCount,
    DateTime? LastHeartbeatUtc,
    string? AlertMessageArabic);

public sealed record SmsOutboxItemDto(
    long Id,
    long? SubscriberId,
    string RecipientPhone,
    string MessageBody,
    SmsMessageType MessageType,
    SmsPriority Priority,
    SmsStatus Status,
    int AttemptCount,
    string? LastError,
    DateTime CreatedAtUtc,
    DateTime? SentAtUtc);

public sealed record SmsOutboxOverviewDto(
    SmsStatusSummaryDto Summary,
    IReadOnlyList<SmsOutboxItemDto> RecentMessages);

public sealed record EnqueueDisconnectionWarningsResultDto(
    int EnqueuedCount,
    int SkippedAlreadyQueuedCount);
