import 'dart:typed_data';

import '../entities/pdf_import.dart';

abstract interface class PdfPicker {
  Future<List<PickedPdf>> pick();

  Future<void> cleanUp();
}

abstract interface class PdfInspector {
  Future<Uint8List?> inspect(String path);
}
