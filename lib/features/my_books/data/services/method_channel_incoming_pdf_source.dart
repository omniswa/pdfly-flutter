import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/pdf_import.dart';
import '../../domain/services/pdf_services.dart';

class MethodChannelIncomingPdfSource implements IncomingPdfSource {
  MethodChannelIncomingPdfSource() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const MethodChannel _channel = MethodChannel(
    'io.github.omniswa.pdfly/incoming',
  );

  final StreamController<List<PickedPdf>> _controller =
      StreamController<List<PickedPdf>>.broadcast();

  @override
  Stream<List<PickedPdf>> get onNew => _controller.stream;

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method == 'onFiles') {
      final files = _parse(call.arguments);
      if (files.isNotEmpty) _controller.add(files);
    }
    return null;
  }

  @override
  Future<List<PickedPdf>> takeInitial() async {
    try {
      return _parse(await _channel.invokeMethod<List<Object?>>('takeInitial'));
    } on MissingPluginException {
      return const []; // Not on Android.
    } on PlatformException catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return const [];
    }
  }

  @override
  Future<void> release(Iterable<PickedPdf> files) async {
    for (final f in files) {
      try {
        final file = File(f.path);
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // MainActivity clears the folder on the next cold start.
      }
    }
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    unawaited(_controller.close());
  }

  static List<PickedPdf> _parse(Object? raw) => [
    for (final item in raw is List ? raw : const [])
      if (item case {'path': final String path, 'name': final String name})
        PickedPdf(path: path, name: name),
  ];
}
