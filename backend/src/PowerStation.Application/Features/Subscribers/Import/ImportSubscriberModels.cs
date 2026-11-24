namespace PowerStation.Application.Features.Subscribers.Import;

public sealed record SubscriberImportRowPreviewDto(
    int RowNumber,
    bool IsValid,
    string FullName,
    string NormalizedPhone,
    string MeterNumber,
    string ZoneName,
    string PlanName,
    int RouteSequence,
    decimal LastMeterReading,
    long OpeningBalance,
    IReadOnlyList<string> Errors);

public sealed record SubscriberImportRowErrorDto(
    int RowNumber,
    string MeterNumber,
    IReadOnlyList<string> Messages);

public sealed record SubscriberImportPreviewDto(
    int TotalRows,
    int ValidCount,
    int InvalidCount,
    IReadOnlyList<string> NewZonesToCreate,
    IReadOnlyList<SubscriberImportRowPreviewDto> Rows,
    IReadOnlyList<SubscriberImportRowErrorDto> Errors);

public sealed record CommitSubscriberImportCommand(
    Stream FileStream,
    string FileName,
    bool SkipInvalidRows = false);

public sealed record SubscriberImportCommitResultDto(
    int TotalRows,
    int ImportedCount,
    int SkippedInvalidCount,
    int CreatedZonesCount,
    int OpeningLedgerEntriesCount,
    IReadOnlyList<SubscriberImportRowErrorDto> Errors);
