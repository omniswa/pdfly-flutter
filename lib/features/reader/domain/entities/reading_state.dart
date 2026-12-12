import 'package:flutter/foundation.dart';

@immutable
class ReadingPosition {
  const ReadingPosition({
    required this.page,
    required this.anchorX,
    required this.anchorY,
    required this.zoom,
  });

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

  final double progress;
  final DateTime lastReadAt;
}
