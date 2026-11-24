using PowerStation.Application.Common.Models;

namespace PowerStation.Application.Common.Interfaces;

public sealed record RawSubscriberImportRow(
    int RowNumber,
    string FullName,
    string Phone,
    string MeterNumber,
    string ZoneName,
    string? PlanName,
    string LastMeterReadingRaw,
    string OpeningBalanceRaw,
    string? RouteSequenceRaw);

public sealed record GeneratedImportTemplate(
    byte[] Content,
    string ContentType,
    string FileName);

public interface ISubscriberImportFileParser
{
    Task<Result<IReadOnlyList<RawSubscriberImportRow>>> ParseAsync(
        Stream fileStream,
        string fileName,
        CancellationToken ct = default);
}

public interface ISubscriberImportTemplateGenerator
{
    GeneratedImportTemplate GenerateExcelTemplate();
    GeneratedImportTemplate GenerateCsvTemplate();
}
