import '../entities/book.dart';

abstract interface class CoverRepository {
  /// Absolute path of the cached cover, downloading it first if needed.
  Future<String> cover(Book book);

  Future<void> prefetch(Iterable<Book> books);
}
