import '../entities/library_book.dart';

abstract interface class CatalogRepository {
  /// Reads the local cache only; never touches the network.
  Future<List<LibraryBook>> readCached();

  /// Fetches the remote catalog and merges it into the cache.
  Future<void> refresh();
}
