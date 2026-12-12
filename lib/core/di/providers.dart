/// Composition root: the only place where interfaces meet implementations.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';

import '../../features/catalog/data/datasources/catalog_local_data_source.dart';
import '../../features/catalog/data/datasources/catalog_remote_data_source.dart';
import '../../features/catalog/data/repositories/book_file_repository_impl.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/data/repositories/cover_repository_impl.dart';
import '../../features/catalog/domain/repositories/book_file_repository.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/repositories/cover_repository.dart';
import '../../features/reader/data/repositories/reader_repositories_impl.dart';
import '../../features/reader/domain/repositories/reader_repositories.dart';
import '../network/http_downloader.dart';
import '../storage/file_store.dart';

/// Overridden in `main` once the async resources exist.
final databaseProvider = Provider<Database>((ref) => throw UnimplementedError());
final fileStoreProvider = Provider<FileStore>((ref) => throw UnimplementedError());

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final httpDownloaderProvider =
    Provider<HttpDownloader>((ref) => HttpDownloader(ref.watch(httpClientProvider)));

final catalogLocalDataSourceProvider = Provider<CatalogLocalDataSource>(
  (ref) => CatalogLocalDataSource(ref.watch(databaseProvider)),
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepositoryImpl(
    CatalogRemoteDataSource(ref.watch(httpDownloaderProvider)),
    ref.watch(catalogLocalDataSourceProvider),
  ),
);

final bookFileRepositoryProvider = Provider<BookFileRepository>(
  (ref) => BookFileRepositoryImpl(
    ref.watch(httpDownloaderProvider),
    ref.watch(fileStoreProvider),
    ref.watch(catalogLocalDataSourceProvider),
  ),
);

final coverRepositoryProvider = Provider<CoverRepository>(
  (ref) => CoverRepositoryImpl(ref.watch(httpDownloaderProvider), ref.watch(fileStoreProvider)),
);

final readingStateRepositoryProvider = Provider<ReadingStateRepository>(
  (ref) => SqliteReadingStateRepository(ref.watch(databaseProvider)),
);

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => SqlitePreferencesRepository(ref.watch(databaseProvider)),
);
