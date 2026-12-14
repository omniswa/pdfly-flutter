import 'package:flutter/foundation.dart';

@immutable
class PickedPdf {
  const PickedPdf({required this.path, required this.name});

  final String path;
  final String name;
}

enum ImportOutcome { imported, duplicate, invalid, passwordProtected, failed }
