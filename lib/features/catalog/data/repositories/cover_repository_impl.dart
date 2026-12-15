import 'dart:collection';

import 'package:pdfly/data/local/cover_file_name.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/http_downloader.dart';
import '../../../../core/storage/file_store.dart';
import '../../domain/entities/book.dart';
import '../../domain/repositories/cover_repository.dart';

class CoverRepositoryImpl implements CoverRepository {
  CoverRepositoryImpl(this._http, this._files);

  final HttpDownloader _http;
  final FileStore _files;

  final Map<String, Future<String>> _inFlight = {};

  @override
  Future<String> cover(Book book) {
    final name = coverFileName(
      id: book.id,
      version: book.version,
      coverPath: book.coverPath,
    );
    return _inFlight[name] ??= _load(book, name).whenComplete(() {
      _inFlight.remove(name);
    });
  }

  Future<String> _load(Book book, String name) async {
    final file = _files.resolve(
      _files.relative(AppConfig.coversDirectory, name),
    );
    if (!await file.exists()) {
      await _http.downloadToFile(
        AppConfig.baseUri.resolve(book.coverPath),
        file,
      );
    }
    return file.path;
  }

  @override
  Future<void> prefetch(Iterable<Book> books) async {
    final queue = Queue<Book>.of(books);
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        try {
          await cover(queue.removeFirst());
        } on AppException {
          // Best effort: the card retries when it becomes visible.
        }
      }
    }

    await Future.wait(
      List.generate(AppConfig.coverPrefetchConcurrency, (_) => worker()),
    );
  }
}
