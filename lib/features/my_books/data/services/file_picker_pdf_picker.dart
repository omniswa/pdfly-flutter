import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/pdf_import.dart';
import '../../domain/services/pdf_services.dart';

class FilePickerPdfPicker implements PdfPicker {
  const FilePickerPdfPicker();

  @override
  Future<List<PickedPdf>> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    return [
      for (final file in files)
        if (file.path case final path?) PickedPdf(path: path, name: file.name),
    ];
  }

  @override
  Future<void> cleanUp() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }
}
