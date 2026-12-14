import 'package:flutter/foundation.dart';

@immutable
class MyBook {
  const MyBook({
    required this.id,
    required this.title,
    required this.filePath,
    required this.sizeBytes,
    required this.addedAt,
    this.coverPath,
    this.progress,
    this.lastReadAt,
  });

  final int id;
  final String title;
  final String filePath;
  final String? coverPath;
  final int sizeBytes;
  final DateTime addedAt;
  final double? progress;
  final DateTime? lastReadAt;

  @override
  bool operator ==(Object other) =>
      other is MyBook &&
      other.id == id &&
      other.title == title &&
      other.filePath == filePath &&
      other.coverPath == coverPath &&
      other.sizeBytes == sizeBytes &&
      other.addedAt == addedAt &&
      other.progress == progress &&
      other.lastReadAt == lastReadAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    filePath,
    coverPath,
    sizeBytes,
    addedAt,
    progress,
    lastReadAt,
  );
}
