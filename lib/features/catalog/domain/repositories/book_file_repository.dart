import '../../../../core/network/cancel_token.dart';
import '../entities/book.dart';
import '../entities/library_book.dart';

abstract interface class BookFileRepository {
  Future<DownloadRecord> download(
    Book book, {
    void Function(double? fraction)? onProgress,
    CancelToken? cancelToken,
  });

  Future<String?> localPath(DownloadRecord record);

  Future<int> sizeOf(DownloadRecord record);

  Future<void> remove(int bookId);
}
