import '../entities/book.dart';

abstract interface class CoverRepository {
  Future<String> cover(Book book);

  Future<void> prefetch(Iterable<Book> books);
}
