import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final class PickedImportFile {
  const PickedImportFile({
    required this.fileName,
    required this.bytes,
  });

  final String fileName;
  final Uint8List bytes;
}

abstract interface class ImportFilePicker {
  Future<PickedImportFile?> pickImportFile();

  Future<String> saveTemplateBytes({
    required String fileName,
    required Uint8List bytes,
  });
}

final class PlatformImportFilePicker implements ImportFilePicker {
  const PlatformImportFilePicker();

  @override
  Future<PickedImportFile?> pickImportFile() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['xlsx', 'csv'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return null;
    }

    final PlatformFile picked = result.files.first;
    Uint8List? bytes = picked.bytes;
    if (bytes == null && picked.path != null) {
      bytes = await File(picked.path!).readAsBytes();
    }

    if (bytes == null || bytes.isEmpty) {
      return null;
    }

    return PickedImportFile(
      fileName: picked.name,
      bytes: bytes,
    );
  }

  @override
  Future<String> saveTemplateBytes({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final String fullPath = p.join(dir.path, fileName);
    final File file = File(fullPath);
    await file.writeAsBytes(bytes, flush: true);
    return fullPath;
  }
}
