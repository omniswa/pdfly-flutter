import 'dart:convert';
import 'dart:io';

import '../../../../core/constants/app_config.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/http_downloader.dart';
import '../../../../core/storage/file_store.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import '../../domain/repositories/book_file_repository.dart';
import '../datasources/catalog_local_data_source.dart';

class BookFileRepositoryImpl implements BookFileRepository {
  const BookFileRepositoryImpl(this._http, this._files, this._local);

  static const String _pdfSignature = '%PDF-';

  final HttpDownloader _http;
  final FileStore _files;
  final CatalogLocalDataSource _local;

  @override
  Future<DownloadRecord> download(Book book, {void Function(double? fraction)? onProgress}) async {
    final previous = await _local.findDownload(book.id);
    final record = DownloadRecord(
      version: book.version,
      relativePath: _files.relative(AppConfig.booksDirectory, '${book.id}_v${book.version}.pdf'),
    );
    // The version query defeats stale CDN copies after a version bump.
    final uri = AppConfig.baseUri
        .resolve(book.filePath)
        .replace(queryParameters: {AppConfig.versionQueryKey: '${book.version}'});

    await _http.downloadToFile(
      uri,
      _files.resolve(record.relativePath),
      onProgress: onProgress,
      validateHeader: (header) => latin1.decode(header).contains(_pdfSignature),
    );
    await _local.saveDownload(book.id, record);

    // The old copy is removed only after the new one is safely recorded.
    if (previous != null && previous.relativePath != record.relativePath) {
      await _deleteQuietly(previous.relativePath);
    }
    return record;
  }

  @override
  Future<String?> localPath(DownloadRecord record) async {
    final file = _files.resolve(record.relativePath);
    return await file.exists() ? file.path : null;
  }

  @override
  Future<void> remove(int bookId) async {
    final record = await _local.findDownload(bookId);
    if (record == null) return;
    await _local.deleteDownload(bookId);
    await _deleteQuietly(record.relativePath);
  }

  Future<void> _deleteQuietly(String relativePath) async {
    try {
      await _files.delete(relativePath);
    } on FileSystemException catch (e) {
      throw StorageException(e);
    }
  }
}
