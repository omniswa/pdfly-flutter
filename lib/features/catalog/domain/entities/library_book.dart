import 'package:flutter/foundation.dart';

import 'book.dart';

enum DownloadStatus { notDownloaded, downloaded, updateAvailable }

@immutable
class DownloadRecord {
  const DownloadRecord({required this.version, required this.relativePath});

  final int version;
  final String relativePath;
}

/// A catalog book joined with what this device knows about it.
@immutable
class LibraryBook {
  const LibraryBook({required this.book, this.download, this.progress});

  final Book book;
  final DownloadRecord? download;

  /// Fraction read, 0..1, or null if never opened.
  final double? progress;

  DownloadStatus get status => switch (download) {
    null => DownloadStatus.notDownloaded,
    final record when record.version < book.version =>
      DownloadStatus.updateAvailable,
    _ => DownloadStatus.downloaded,
  };
}
