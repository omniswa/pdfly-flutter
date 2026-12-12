import '../../domain/entities/library_book.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_local_data_source.dart';
import '../datasources/catalog_remote_data_source.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._remote, this._local);

  final CatalogRemoteDataSource _remote;
  final CatalogLocalDataSource _local;

  @override
  Future<List<LibraryBook>> readCached() => _local.readAll();

  @override
  Future<void> refresh() async => _local.replaceCatalog(await _remote.fetch());
}
