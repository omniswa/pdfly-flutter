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

  @override
  bool operator ==(Object other) =>
      other is ReadingPosition &&
      other.page == page &&
      other.anchorX == anchorX &&
      other.anchorY == anchorY &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(page, anchorX, anchorY, zoom);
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

  @override
  bool operator ==(Object other) =>
      other is ReadingState &&
      other.bookId == bookId &&
      other.position == position &&
      other.totalPages == totalPages &&
      other.progress == progress &&
      other.lastReadAt == lastReadAt;

  @override
  int get hashCode =>
      Object.hash(bookId, position, totalPages, progress, lastReadAt);
}
