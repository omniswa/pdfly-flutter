import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfly/core/network/cancel_token.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import 'catalog_controller.dart';

final downloadControllerProvider =
    NotifierProvider<DownloadController, Map<int, double?>>(
      DownloadController.new,
    );

class DownloadController extends Notifier<Map<int, double?>> {
  static const double _progressStep = 0.01;

  final Map<int, Future<DownloadRecord>> _inFlight = {};
  final Map<int, CancelToken> _tokens = {};

  @override
  Map<int, double?> build() => const {};

  Future<DownloadRecord> download(Book book) =>
      _inFlight[book.id] ??= _run(book).whenComplete(() {
        _inFlight.remove(book.id);
      });

  void cancel(int bookId) => _tokens[bookId]?.cancel();

  Future<DownloadRecord> _run(Book book) async {
    final token = _tokens[book.id] = CancelToken();
    state = {...state, book.id: null};
    try {
      final record = await ref
          .read(bookFileRepositoryProvider)
          .download(
            book,
            cancelToken: token,
            onProgress: (fraction) {
              final last = state[book.id];
              if (fraction != null &&
                  (last == null ||
                      fraction - last >= _progressStep ||
                      fraction >= 1)) {
                state = {...state, book.id: fraction};
              }
            },
          );
      await ref.read(catalogControllerProvider.notifier).reloadFromCache();
      return record;
    } finally {
      _tokens.remove(book.id);
      state = {...state}..remove(book.id);
    }
  }

  Future<void> remove(int bookId) async {
    await ref.read(bookFileRepositoryProvider).remove(bookId);
    await ref.read(catalogControllerProvider.notifier).reloadFromCache();
  }
}
