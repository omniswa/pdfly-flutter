import 'package:flutter/foundation.dart';

import 'book.dart';

enum DownloadStatus { notDownloaded, downloaded, updateAvailable }

@immutable
class DownloadRecord {
  const DownloadRecord({required this.version, required this.relativePath});

  final int version;
  final String relativePath;

  @override
  bool operator ==(Object other) =>
      other is DownloadRecord &&
      other.version == version &&
      other.relativePath == relativePath;

  @override
  int get hashCode => Object.hash(version, relativePath);
}

@immutable
class LibraryBook {
  const LibraryBook({
    required this.book,
    this.download,
    this.progress,
    this.lastReadAt,
  });

  final Book book;
  final DownloadRecord? download;

  final double? progress;

  final DateTime? lastReadAt;

  DownloadStatus get status => switch (download) {
    null => DownloadStatus.notDownloaded,
    final record when record.version < book.version =>
      DownloadStatus.updateAvailable,
    _ => DownloadStatus.downloaded,
  };

  @override
  bool operator ==(Object other) =>
      other is LibraryBook &&
      other.book == book &&
      other.download == download &&
      other.progress == progress &&
      other.lastReadAt == lastReadAt;

  @override
  int get hashCode => Object.hash(book, download, progress, lastReadAt);
}
