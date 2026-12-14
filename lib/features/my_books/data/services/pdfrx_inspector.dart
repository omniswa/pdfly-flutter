import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/services/pdf_services.dart';

class PdfrxInspector implements PdfInspector {
  const PdfrxInspector();

  static const double _coverWidth = 600;
  static const double _coverMaxHeight = 1200;
  static const int _white = 0xFFFFFFFF;

  @override
  Future<Uint8List?> inspect(String path) async {
    await pdfrxFlutterInitialize();

    final PdfDocument document;
    try {
      document = await PdfDocument.openFile(path);
    } on PdfPasswordException {
      throw const PasswordProtectedException();
    } catch (error) {
      throw InvalidDocumentException(error);
    }

    try {
      if (document.pages.isEmpty) throw const InvalidDocumentException();
      return await _renderCover(document.pages.first);
    } finally {
      await document.dispose();
    }
  }

  Future<Uint8List?> _renderCover(PdfPage page) async {
    try {
      final scale = math.min(
        _coverWidth / page.width,
        _coverMaxHeight / page.height,
      );
      final rendered = await page.render(
        fullWidth: page.width * scale,
        fullHeight: page.height * scale,
        backgroundColor: _white,
      );
      if (rendered == null) return null;
      try {
        final image = await rendered.createImage();
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          return data?.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          image.dispose();
        }
      } finally {
        rendered.dispose();
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return null;
    }
  }
}
