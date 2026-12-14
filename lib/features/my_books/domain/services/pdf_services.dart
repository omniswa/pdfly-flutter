import 'dart:typed_data';

import '../entities/pdf_import.dart';

abstract interface class PdfPicker {
  Future<List<PickedPdf>> pick();

  Future<void> cleanUp();
}

abstract interface class PdfInspector {
  Future<Uint8List?> inspect(String path);
}

abstract interface class IncomingPdfSource {
  /// Files that launched the app, if any. Hands them over once.
  Future<List<PickedPdf>> takeInitial();

  /// Files delivered while the app is already running.
  Stream<List<PickedPdf>> get onNew;

  /// Deletes the temporary copies once they have been imported.
  Future<void> release(Iterable<PickedPdf> files);
}
