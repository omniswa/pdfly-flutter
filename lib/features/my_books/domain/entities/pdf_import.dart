import 'package:flutter/foundation.dart';

@immutable
class PickedPdf {
  const PickedPdf({required this.path, required this.name});

  final String path;
  final String name;
}

@immutable
class ImportResult {
  const ImportResult(this.outcome, [this.bookId]);

  final ImportOutcome outcome;

  final int? bookId;
}

enum ImportOutcome { imported, duplicate, invalid, passwordProtected, failed }
