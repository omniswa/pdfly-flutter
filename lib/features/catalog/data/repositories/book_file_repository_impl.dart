import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/cancel_token.dart';
import '../../../../core/network/download_progress.dart';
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
  Future<DownloadRecord> download(
    Book book, {
    void Function(DownloadProgress progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final previous = await _local.findDownload(book.id);
    final record = DownloadRecord(
      version: book.version,
      relativePath: _files.relative(
        AppConfig.booksDirectory,
        '${book.id}_v${book.version}.pdf',
      ),
    );
    final uri = AppConfig.baseUri
        .resolve(book.filePath)
        .replace(
          queryParameters: {AppConfig.versionQueryKey: '${book.version}'},
        );

    await _http.downloadToFile(
      uri,
      _files.resolve(record.relativePath),
      onProgress: onProgress,
      cancelToken: cancelToken,
      resume: true,
      validateHeader: (header) => latin1.decode(header).contains(_pdfSignature),
    );
    await _local.saveDownload(book.id, record);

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
  Future<int> sizeOf(DownloadRecord record) async {
    final file = _files.resolve(record.relativePath);
    return await file.exists() ? file.length() : 0;
  }

  @override
  Future<void> remove(int bookId) async {
    final record = await _local.findDownload(bookId);
    if (record == null) return;
    await _local.deleteDownload(bookId);
    try {
      await _files.delete(record.relativePath);
    } on FileSystemException catch (e) {
      throw StorageException(e);
    }
  }

  Future<void> _deleteQuietly(String relativePath) async {
    try {
      await _files.delete(relativePath);
    } on FileSystemException catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }
}
