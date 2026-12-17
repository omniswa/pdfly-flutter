import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/network/cancel_token.dart';
import '../../../../core/network/download_progress.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import 'catalog_controller.dart';

@immutable
class ActiveDownload {
  const ActiveDownload(this.bookId, [this.progress]);

  final int bookId;
  final DownloadProgress? progress;
  double? get fraction => progress?.fraction;

  @override
  bool operator ==(Object other) =>
      other is ActiveDownload &&
      other.bookId == bookId &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(bookId, progress);
}

final downloadControllerProvider =
    NotifierProvider<DownloadController, ActiveDownload?>(
      DownloadController.new,
    );

class DownloadController extends Notifier<ActiveDownload?> {
  static const double _progressStep = 0.01;

  Future<DownloadRecord>? _current;
  CancelToken? _token;

  @override
  ActiveDownload? build() => null;

  Future<DownloadRecord> download(Book book) {
    final active = state;
    if (active != null) {
      if (active.bookId == book.id) return _current!;
      throw StateError('Another download is already in progress.');
    }
    return _current = _run(book).whenComplete(() => _current = null);
  }

  void cancel(int bookId) {
    if (state?.bookId == bookId) _token?.cancel();
  }

  Future<DownloadRecord> _run(Book book) async {
    final token = _token = CancelToken();
    state = ActiveDownload(book.id);
    try {
      final record = await ref
          .read(bookFileRepositoryProvider)
          .download(
            book,
            cancelToken: token,
            onProgress: (progress) {
              final last = state?.progress;
              final fraction = progress.fraction;
              final shouldUpdate =
                  last == null ||
                  progress.receivedBytes < last.receivedBytes ||
                  (fraction != null &&
                      (last.fraction == null ||
                          fraction - last.fraction! >= _progressStep ||
                          fraction >= 1)) ||
                  (fraction == null &&
                      progress.receivedBytes - last.receivedBytes >=
                          256 * 1024);
              if (shouldUpdate) {
                state = ActiveDownload(book.id, progress);
              }
            },
          );
      await ref.read(catalogControllerProvider.notifier).reloadFromCache();
      return record;
    } finally {
      _token = null;
      state = null;
    }
  }

  Future<void> remove(int bookId) => removeMany([bookId]);

  Future<void> removeMany(Iterable<int> bookIds) async {
    final files = ref.read(bookFileRepositoryProvider);
    try {
      for (final id in bookIds) {
        if (id != state?.bookId) await files.remove(id);
      }
    } finally {
      await ref.read(catalogControllerProvider.notifier).reloadFromCache();
    }
  }
}
