using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using PowerStation.API.Common;
using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Application.Features.Subscribers.Import;

namespace PowerStation.API.Controllers;

[ApiController]
[Authorize(Roles = "Admin")]
[Route("api/v1/admin/subscribers/import")]
public sealed class SubscriberImportController : ApiControllerBase
{
    private readonly ISubscriberImportTemplateGenerator _templateGenerator;
    private readonly PreviewSubscriberImportHandler _previewHandler;
    private readonly CommitSubscriberImportHandler _commitHandler;

    public SubscriberImportController(
        ISubscriberImportTemplateGenerator templateGenerator,
        PreviewSubscriberImportHandler previewHandler,
        CommitSubscriberImportHandler commitHandler)
    {
        _templateGenerator = templateGenerator;
        _previewHandler = previewHandler;
        _commitHandler = commitHandler;
    }

    [HttpGet("template")]
    public IActionResult DownloadTemplate([FromQuery] string format = "xlsx")
    {
        var template = string.Equals(format, "csv", StringComparison.OrdinalIgnoreCase)
            ? _templateGenerator.GenerateCsvTemplate()
            : _templateGenerator.GenerateExcelTemplate();

        return File(template.Content, template.ContentType, template.FileName);
    }

    [HttpPost("preview")]
    [RequestSizeLimit(10 * 1024 * 1024)]
    public async Task<IActionResult> Preview(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
        {
            return FromResult(Result<SubscriberImportPreviewDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "يرجى إرفاق ملف المشتركين (.xlsx أو .csv) للمعاينة."));
        }

        await using var stream = file.OpenReadStream();
        return FromResult(await _previewHandler.HandleAsync(stream, file.FileName, ct));
    }

    [HttpPost("commit")]
    [RequestSizeLimit(10 * 1024 * 1024)]
    public async Task<IActionResult> Commit(
        IFormFile? file,
        [FromQuery] bool skipInvalidRows = false,
        CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
        {
            return FromResult(Result<SubscriberImportCommitResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "يرجى إرفاق ملف المشتركين (.xlsx أو .csv) للاعتماد."));
        }

        await using var stream = file.OpenReadStream();
        return FromResult(await _commitHandler.HandleAsync(
            new CommitSubscriberImportCommand(stream, file.FileName, skipInvalidRows),
            ct));
    }
}
