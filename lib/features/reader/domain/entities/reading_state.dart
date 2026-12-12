import 'package:flutter/foundation.dart';

/// Layout-independent reading position. The anchor is the viewport centre,
/// expressed as a fraction of the current page, so it restores exactly even
/// after a change of spacing, screen size or orientation.
@immutable
class ReadingPosition {
  const ReadingPosition({
    required this.page,
    required this.anchorX,
    required this.anchorY,
    required this.zoom,
  });

  /// 1-based page number.
  final int page;
  final double anchorX;
  final double anchorY;
  final double zoom;
}

@immutable
class ReadingState {
  const ReadingState({
    required this.bookId,
    required this.position,
    required this.totalPages,
    required this.progress,
    required this.lastReadAt,
  });

  final int bookId;
  final ReadingPosition position;
  final int totalPages;

  /// Fraction read, 0..1.
  final double progress;
  final DateTime lastReadAt;
}
