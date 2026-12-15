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
  Future<List<PickedPdf>> takeInitial();

  Stream<List<PickedPdf>> get onNew;

  Future<void> release(Iterable<PickedPdf> files);
}
