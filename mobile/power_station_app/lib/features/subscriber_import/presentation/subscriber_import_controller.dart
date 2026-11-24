import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_result.dart';
import '../../../core/providers/app_providers.dart';
import '../../subscribers/presentation/subscribers_controller.dart';
import '../data/import_file_picker.dart';
import '../data/subscriber_import_repository.dart';

sealed class SubscriberImportState {
  const SubscriberImportState();
}

final class ImportIdle extends SubscriberImportState {
  const ImportIdle({this.savedTemplatePath});

  final String? savedTemplatePath;
}

final class ImportLoadingPreview extends SubscriberImportState {
  const ImportLoadingPreview({required this.fileName});

  final String fileName;
}

final class ImportPreviewReady extends SubscriberImportState {
  const ImportPreviewReady({
    required this.fileName,
    required this.fileBytes,
    required this.preview,
    this.savedTemplatePath,
  });

  final String fileName;
  final Uint8List fileBytes;
  final SubscriberImportPreview preview;
  final String? savedTemplatePath;
}

final class ImportCommitting extends SubscriberImportState {
  const ImportCommitting({
    required this.fileName,
    required this.preview,
  });

  final String fileName;
  final SubscriberImportPreview preview;
}

final class ImportCompleted extends SubscriberImportState {
  const ImportCompleted({
    required this.fileName,
    required this.summary,
  });

  final String fileName;
  final SubscriberImportCommitSummary summary;
}

final class ImportError extends SubscriberImportState {
  const ImportError({
    required this.message,
    this.fileName,
  });

  final String message;
  final String? fileName;
}

final NotifierProvider<SubscriberImportController, SubscriberImportState>
    subscriberImportControllerProvider =
    NotifierProvider<SubscriberImportController, SubscriberImportState>(
  SubscriberImportController.new,
);

final class SubscriberImportController extends Notifier<SubscriberImportState> {
  @override
  SubscriberImportState build() => const ImportIdle();

  void reset() {
    state = const ImportIdle();
  }

  Future<void> downloadTemplate({String format = 'xlsx'}) async {
    final AppResult<Uint8List> result =
        await ref.read(subscriberImportRepositoryProvider).downloadTemplate(format: format);

    switch (result) {
      case AppSuccess<Uint8List>(:final Uint8List data):
        final String fileName = format.toLowerCase() == 'csv'
            ? 'PowerStation_Subscribers_Template.csv'
            : 'PowerStation_Subscribers_Template.xlsx';
        final String path = await ref
            .read(importFilePickerProvider)
            .saveTemplateBytes(fileName: fileName, bytes: data);

        final SubscriberImportState current = state;
        if (current is ImportPreviewReady) {
          state = ImportPreviewReady(
            fileName: current.fileName,
            fileBytes: current.fileBytes,
            preview: current.preview,
            savedTemplatePath: path,
          );
        } else {
          state = ImportIdle(savedTemplatePath: path);
        }
      case AppFailure<Uint8List>(:final String message):
        state = ImportError(message: message);
    }
  }

  Future<void> pickAndPreviewFile() async {
    final PickedImportFile? picked =
        await ref.read(importFilePickerProvider).pickImportFile();
    if (picked == null) {
      return;
    }

    state = ImportLoadingPreview(fileName: picked.fileName);

    final AppResult<SubscriberImportPreview> result =
        await ref.read(subscriberImportRepositoryProvider).previewImport(
              fileName: picked.fileName,
              bytes: picked.bytes,
            );

    switch (result) {
      case AppSuccess<SubscriberImportPreview>(:final SubscriberImportPreview data):
        state = ImportPreviewReady(
          fileName: picked.fileName,
          fileBytes: picked.bytes,
          preview: data,
        );
      case AppFailure<SubscriberImportPreview>(:final String message):
        state = ImportError(message: message, fileName: picked.fileName);
    }
  }

  Future<void> commitPreviewedFile() async {
    final SubscriberImportState current = state;
    if (current is! ImportPreviewReady || !current.preview.canCommit) {
      return;
    }

    state = ImportCommitting(
      fileName: current.fileName,
      preview: current.preview,
    );

    final AppResult<SubscriberImportCommitSummary> result =
        await ref.read(subscriberImportRepositoryProvider).commitImport(
              fileName: current.fileName,
              bytes: current.fileBytes,
            );

    switch (result) {
      case AppSuccess<SubscriberImportCommitSummary>(
          :final SubscriberImportCommitSummary data,
        ):
        // Trigger immediate SyncEngine pull so newly imported subscribers & zones
        // populate local Drift SQLite immediately for <50ms offline lookup.
        await ref.read(syncEngineProvider).syncIfNeeded(force: true);
        ref.read(syncStateVersionProvider.notifier).state++;
        await ref.read(subscribersControllerProvider.notifier).search('');

        state = ImportCompleted(fileName: current.fileName, summary: data);
      case AppFailure<SubscriberImportCommitSummary>(:final String message):
        state = ImportError(message: message, fileName: current.fileName);
    }
  }
}
