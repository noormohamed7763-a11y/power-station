using PowerStation.Application.Common.Interfaces;
using PowerStation.Application.Common.Models;
using PowerStation.Domain.Entities;
using PowerStation.Domain.Enums;
using PowerStation.Domain.Exceptions;

namespace PowerStation.Application.Features.Subscribers.Import;

public sealed class CommitSubscriberImportHandler
{
    private readonly ICurrentTenantProvider _tenantProvider;
    private readonly IDateTimeProvider _dateTimeProvider;
    private readonly ISubscriberImportFileParser _fileParser;
    private readonly ISubscriberRepository _subscriberRepository;
    private readonly IZoneRepository _zoneRepository;
    private readonly ISubscriptionPlanRepository _subscriptionPlanRepository;
    private readonly ILedgerRepository _ledgerRepository;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IStationRepository? _stationRepository;

    public CommitSubscriberImportHandler(
        ICurrentTenantProvider tenantProvider,
        IDateTimeProvider dateTimeProvider,
        ISubscriberImportFileParser fileParser,
        ISubscriberRepository subscriberRepository,
        IZoneRepository zoneRepository,
        ISubscriptionPlanRepository subscriptionPlanRepository,
        ILedgerRepository ledgerRepository,
        IUnitOfWork unitOfWork,
        IStationRepository? stationRepository = null)
    {
        _tenantProvider = tenantProvider;
        _dateTimeProvider = dateTimeProvider;
        _fileParser = fileParser;
        _subscriberRepository = subscriberRepository;
        _zoneRepository = zoneRepository;
        _subscriptionPlanRepository = subscriptionPlanRepository;
        _ledgerRepository = ledgerRepository;
        _unitOfWork = unitOfWork;
        _stationRepository = stationRepository;
    }

    public async Task<Result<SubscriberImportCommitResultDto>> HandleAsync(
        CommitSubscriberImportCommand command,
        CancellationToken ct = default)
    {
        ArgumentNullException.ThrowIfNull(command);
        ArgumentNullException.ThrowIfNull(command.FileStream);

        if (_tenantProvider.Role != UserRole.Admin)
        {
            return Result<SubscriberImportCommitResultDto>.Failure(
                ApplicationErrorCodes.Forbidden,
                "اعتماد استيراد المشتركين متاح للمدير فقط.");
        }

        if (_stationRepository is not null)
        {
            var station = await _stationRepository.GetByIdAsync(_tenantProvider.StationId, ct);
            var licenseError = LicenseGuard.CheckNewOperations(station, _dateTimeProvider.UtcNow);
            if (licenseError is not null)
            {
                return Result<SubscriberImportCommitResultDto>.Failure(licenseError);
            }
        }

        var parsedResult = await _fileParser.ParseAsync(command.FileStream, command.FileName, ct);
        if (parsedResult.IsFailure)
        {
            return Result<SubscriberImportCommitResultDto>.Failure(parsedResult.Error!);
        }

        if (parsedResult.Value!.Count == 0)
        {
            return Result<SubscriberImportCommitResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "الملف المرفوع فارغ ولا يحتوي على بيانات مشتركين.");
        }

        long stationId = _tenantProvider.StationId;
        var existingSubscribers = await _subscriberRepository.GetAllByStationAsync(stationId, ct);
        var existingZones = await _zoneRepository.GetAllByStationAsync(stationId, ct);
        var plans = await _subscriptionPlanRepository.GetAllByStationAsync(stationId, ct);

        var summary = SubscriberImportValidator.ValidateRows(
            parsedResult.Value,
            existingSubscribers,
            existingZones,
            plans);

        if (!command.SkipInvalidRows && summary.Preview.InvalidCount > 0)
        {
            var firstErr = summary.Preview.Errors[0];
            string firstReason = string.Join("، ", firstErr.Messages);
            return Result<SubscriberImportCommitResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                $"يحتوي الملف على {summary.Preview.InvalidCount} صفوف غير صالحة (مثال الصف {firstErr.RowNumber}: {firstReason}). يرجى تصحيح الأخطاء قبل الاعتماد.");
        }

        if (summary.ValidRows.Count == 0)
        {
            return Result<SubscriberImportCommitResultDto>.Failure(
                ApplicationErrorCodes.ValidationFailed,
                "لا توجد صفوف صالحة للاستيراد في الملف المرفوع.");
        }

        DateTime now = _dateTimeProvider.UtcNow;
        await _unitOfWork.BeginTransactionAsync(ct);

        try
        {
            var zoneIdByKey = new Dictionary<string, long>(StringComparer.OrdinalIgnoreCase);
            int maxZoneSortOrder = 0;
            foreach (var z in existingZones)
            {
                zoneIdByKey.TryAdd(SubscriberImportValidator.NormalizeLookupKey(z.Name), z.Id);
                if (z.SortOrder > maxZoneSortOrder)
                {
                    maxZoneSortOrder = z.SortOrder;
                }
            }

            var createdZones = new List<Zone>(summary.MissingZonesByKey.Count);
            foreach (var (zoneKey, zoneName) in summary.MissingZonesByKey)
            {
                maxZoneSortOrder++;
                var newZone = Zone.Create(stationId, zoneName, maxZoneSortOrder);
                await _zoneRepository.AddAsync(newZone, ct);
                createdZones.Add(newZone);
            }

            if (createdZones.Count > 0)
            {
                await _unitOfWork.SaveChangesAsync(ct);
                foreach (var created in createdZones)
                {
                    zoneIdByKey[SubscriberImportValidator.NormalizeLookupKey(created.Name)] = created.Id;
                }
            }

            var subscribersToInsert = new List<(Subscriber Entity, long OpeningBalance)>(summary.ValidRows.Count);
            var subscriberEntities = new List<Subscriber>(summary.ValidRows.Count);

            foreach (var row in summary.ValidRows)
            {
                long resolvedZoneId = zoneIdByKey[row.NormalizedZoneKey];
                var subscriber = Subscriber.Create(
                    stationId,
                    resolvedZoneId,
                    row.SubscriptionPlanId,
                    row.RouteSequence,
                    row.FullName,
                    row.NormalizedName,
                    row.NormalizedPhone,
                    row.MeterNumber,
                    row.LastMeterReading,
                    now);

                subscriberEntities.Add(subscriber);
                subscribersToInsert.Add((subscriber, row.OpeningBalance));
            }

            await _subscriberRepository.AddRangeAsync(subscriberEntities, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            var openingEntries = new List<LedgerEntry>();
            foreach (var (subscriber, openingBalance) in subscribersToInsert)
            {
                if (openingBalance == 0L)
                {
                    continue;
                }

                var entry = subscriber.ApplyLedgerMovement(
                    LedgerEntryType.OpeningBalance,
                    openingBalance,
                    null,
                    _tenantProvider.UserId,
                    "رصيد افتتاحي عند الاستيراد الجماعي",
                    now);

                openingEntries.Add(entry);
            }

            if (openingEntries.Count > 0)
            {
                await _ledgerRepository.AddRangeAsync(openingEntries, ct);
                await _unitOfWork.SaveChangesAsync(ct);
            }

            await _unitOfWork.CommitTransactionAsync(ct);

            return Result<SubscriberImportCommitResultDto>.Success(new SubscriberImportCommitResultDto(
                TotalRows: summary.Preview.TotalRows,
                ImportedCount: subscriberEntities.Count,
                SkippedInvalidCount: summary.Preview.InvalidCount,
                CreatedZonesCount: createdZones.Count,
                OpeningLedgerEntriesCount: openingEntries.Count,
                Errors: summary.Preview.Errors));
        }
        catch (DomainException ex)
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            return Result<SubscriberImportCommitResultDto>.Failure(ex.ErrorCode, ex.Message);
        }
        catch
        {
            await _unitOfWork.RollbackTransactionAsync(ct);
            throw;
        }
    }
}
