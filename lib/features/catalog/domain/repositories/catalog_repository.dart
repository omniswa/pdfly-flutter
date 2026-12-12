import '../entities/library_book.dart';

abstract interface class CatalogRepository {
  Future<List<LibraryBook>> readCached();

  Future<void> refresh();
}
