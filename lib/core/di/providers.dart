library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:pdfly/features/my_books/data/services/method_channel_incoming_pdf_source.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/catalog/data/datasources/catalog_local_data_source.dart';
import '../../features/catalog/data/datasources/catalog_remote_data_source.dart';
import '../../features/catalog/data/repositories/book_file_repository_impl.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/data/repositories/cover_repository_impl.dart';
import '../../features/catalog/domain/repositories/book_file_repository.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/repositories/cover_repository.dart';
import '../../features/my_books/data/datasources/my_books_local_data_source.dart';
import '../../features/my_books/data/repositories/my_books_repository_impl.dart';
import '../../features/my_books/data/services/file_picker_pdf_picker.dart';
import '../../features/my_books/data/services/pdfrx_inspector.dart';
import '../../features/my_books/domain/repositories/my_books_repository.dart';
import '../../features/my_books/domain/services/pdf_services.dart';
import '../../features/reader/data/repositories/reader_repositories_impl.dart';
import '../../features/reader/domain/repositories/reader_repositories.dart';
import '../network/http_downloader.dart';
import '../storage/file_store.dart';

final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError(),
);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final httpDownloaderProvider = Provider<HttpDownloader>(
  (ref) => HttpDownloader(ref.watch(httpClientProvider)),
);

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

final readingStateRepositoryProvider = Provider<ReadingStateRepository>(
  (ref) => SqliteReadingStateRepository(ref.watch(databaseProvider)),
);

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => SqlitePreferencesRepository(ref.watch(databaseProvider)),
);

final fileStoreProvider = Provider<FileStore>(
  (ref) => throw UnimplementedError(),
);

final coverStoreProvider = Provider<FileStore>(
  (ref) => throw UnimplementedError(),
);

final coverRepositoryProvider = Provider<CoverRepository>(
  (ref) => CoverRepositoryImpl(
    ref.watch(httpDownloaderProvider),
    ref.watch(coverStoreProvider),
  ),
);

final myBooksDatabaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError(),
);

final pdfPickerProvider = Provider<PdfPicker>(
  (ref) => const FilePickerPdfPicker(),
);

final pdfInspectorProvider = Provider<PdfInspector>(
  (ref) => const PdfrxInspector(),
);

final myBooksRepositoryProvider = Provider<MyBooksRepository>(
  (ref) => MyBooksRepositoryImpl(
    MyBooksLocalDataSource(ref.watch(myBooksDatabaseProvider)),
    ref.watch(fileStoreProvider),
    ref.watch(pdfInspectorProvider),
  ),
);

final myReadingStateRepositoryProvider = Provider<ReadingStateRepository>(
  (ref) => SqliteReadingStateRepository(ref.watch(myBooksDatabaseProvider)),
);

final incomingPdfSourceProvider = Provider<IncomingPdfSource>((ref) {
  final source = MethodChannelIncomingPdfSource();
  ref.onDispose(source.dispose);
  return source;
});
