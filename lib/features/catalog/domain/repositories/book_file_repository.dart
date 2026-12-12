import '../entities/book.dart';
import '../entities/library_book.dart';

abstract interface class BookFileRepository {
  /// Downloads (or re-downloads) the PDF and records it.
  Future<DownloadRecord> download(Book book, {void Function(double? fraction)? onProgress});

  /// Absolute path of a downloaded file, or null if it is missing on disk.
  Future<String?> localPath(DownloadRecord record);

  Future<void> remove(int bookId);
}
