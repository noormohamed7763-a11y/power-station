import 'dart:collection';
import 'dart:typed_data';

import '../../../core/errors/app_result.dart';
import '../../../core/network/api_client.dart';

final class SubscriberImportRowError {
  SubscriberImportRowError({
    required this.rowNumber,
    required this.meterNumber,
    required List<String> messages,
  }) : messages = UnmodifiableListView<String>(messages);

  final int rowNumber;
  final String meterNumber;
  final UnmodifiableListView<String> messages;
}

final class SubscriberImportPreview {
  SubscriberImportPreview({
    required this.totalRows,
    required this.validCount,
    required this.invalidCount,
    List<String> newZonesToCreate = const <String>[],
    List<SubscriberImportRowError> errors = const <SubscriberImportRowError>[],
  })  : newZonesToCreate = UnmodifiableListView<String>(newZonesToCreate),
        errors = UnmodifiableListView<SubscriberImportRowError>(errors);

  final int totalRows;
  final int validCount;
  final int invalidCount;
  final UnmodifiableListView<String> newZonesToCreate;
  final UnmodifiableListView<SubscriberImportRowError> errors;

  bool get canCommit => invalidCount == 0 && validCount > 0;
}

final class SubscriberImportCommitSummary {
  const SubscriberImportCommitSummary({
    required this.totalRows,
    required this.importedCount,
    required this.skippedInvalidCount,
    required this.createdZonesCount,
    required this.openingLedgerEntriesCount,
  });

  final int totalRows;
  final int importedCount;
  final int skippedInvalidCount;
  final int createdZonesCount;
  final int openingLedgerEntriesCount;
}

abstract interface class SubscriberImportDataSource {
  Future<AppResult<Uint8List>> downloadTemplate({String format = 'xlsx'});

  Future<AppResult<SubscriberImportPreview>> previewImport({
    required String fileName,
    required Uint8List bytes,
  });

  Future<AppResult<SubscriberImportCommitSummary>> commitImport({
    required String fileName,
    required Uint8List bytes,
  });
}

final class SubscriberImportRepository implements SubscriberImportDataSource {
  const SubscriberImportRepository(this._apiClient);

  final PowerStationApiClient _apiClient;

  @override
  Future<AppResult<Uint8List>> downloadTemplate({String format = 'xlsx'}) =>
      _apiClient.getBytes(
        '/api/v1/admin/subscribers/import/template',
        queryParameters: <String, Object?>{'format': format},
      );

  @override
  Future<AppResult<SubscriberImportPreview>> previewImport({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final AppResult<Object?> result = await _apiClient.postMultipart(
      '/api/v1/admin/subscribers/import/preview',
      fileField: 'file',
      fileName: fileName,
      fileBytes: bytes,
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<SubscriberImportPreview>(
          code: code,
          message: message,
          statusCode: statusCode,
        ),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};

          final List<String> newZones = <String>[];
          final Object? rawZones = map['newZonesToCreate'];
          if (rawZones is List<Object?>) {
            for (final Object? z in rawZones) {
              if (z is String) {
                newZones.add(z);
              }
            }
          }

          final List<SubscriberImportRowError> errors = <SubscriberImportRowError>[];
          final Object? rawErrors = map['errors'];
          if (rawErrors is List<Object?>) {
            for (final Object? e in rawErrors) {
              if (e is Map<String, Object?>) {
                final List<String> msgs = <String>[];
                final Object? rawMsgs = e['messages'];
                if (rawMsgs is List<Object?>) {
                  for (final Object? m in rawMsgs) {
                    if (m is String) {
                      msgs.add(m);
                    }
                  }
                }
                errors.add(
                  SubscriberImportRowError(
                    rowNumber: _asInt(e['rowNumber']) ?? 0,
                    meterNumber: (e['meterNumber'] as String?) ?? '',
                    messages: msgs,
                  ),
                );
              }
            }
          }

          return AppSuccess<SubscriberImportPreview>(
            SubscriberImportPreview(
              totalRows: _asInt(map['totalRows']) ?? 0,
              validCount: _asInt(map['validCount']) ?? 0,
              invalidCount: _asInt(map['invalidCount']) ?? 0,
              newZonesToCreate: newZones,
              errors: errors,
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  @override
  Future<AppResult<SubscriberImportCommitSummary>> commitImport({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final AppResult<Object?> result = await _apiClient.postMultipart(
      '/api/v1/admin/subscribers/import/commit',
      fileField: 'file',
      fileName: fileName,
      fileBytes: bytes,
    );

    return switch (result) {
      AppFailure<Object?>(:final String code, :final String message, :final int? statusCode) =>
        AppFailure<SubscriberImportCommitSummary>(
          code: code,
          message: message,
          statusCode: statusCode,
        ),
      AppSuccess<Object?>(:final Object? data, :final DateTime? serverTimeUtc) => () {
          final Map<String, Object?> map =
              data is Map<String, Object?> ? data : const <String, Object?>{};
          return AppSuccess<SubscriberImportCommitSummary>(
            SubscriberImportCommitSummary(
              totalRows: _asInt(map['totalRows']) ?? 0,
              importedCount: _asInt(map['importedCount']) ?? 0,
              skippedInvalidCount: _asInt(map['skippedInvalidCount']) ?? 0,
              createdZonesCount: _asInt(map['createdZonesCount']) ?? 0,
              openingLedgerEntriesCount: _asInt(map['openingLedgerEntriesCount']) ?? 0,
            ),
            serverTimeUtc: serverTimeUtc,
          );
        }(),
    };
  }

  static int? _asInt(Object? raw) => raw is int ? raw : (raw is num ? raw.toInt() : null);
}
