import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/library_book.dart';

@immutable
class CatalogState {
  const CatalogState(this.books, {this.refreshError});
  final List<LibraryBook> books;
  final Object? refreshError;

  @override
  bool operator ==(Object other) =>
      other is CatalogState &&
      other.refreshError == refreshError &&
      listEquals(other.books, books);

  @override
  int get hashCode => Object.hash(refreshError, Object.hashAll(books));
}

final catalogControllerProvider =
    AsyncNotifierProvider<CatalogController, CatalogState>(
      CatalogController.new,
    );

class CatalogController extends AsyncNotifier<CatalogState> {
  Future<void>? _refreshing;

  @override
  Future<CatalogState> build() async {
    final repository = ref.watch(catalogRepositoryProvider);
    final cached = await repository.readCached();
    if (cached.isNotEmpty) {
      unawaited(Future(refresh));
      return CatalogState(cached);
    }
    await repository.refresh();
    final fresh = await repository.readCached();
    _prefetchCovers(fresh);
    return CatalogState(fresh);
  }

  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    if (!ref.mounted) return;
    if (!state.hasValue) {
      ref.invalidateSelf();
      return;
    }
    final repository = ref.read(catalogRepositoryProvider);
    try {
      await repository.refresh();
      final books = await repository.readCached();
      if (!ref.mounted) return;
      state = AsyncData(CatalogState(books));
      _prefetchCovers(books);
    } on Exception catch (error) {
      if (!ref.mounted) return;
      state = AsyncData(
        CatalogState(state.value?.books ?? const [], refreshError: error),
      );
    }
  }

  Future<void> reloadFromCache() async {
    final books = await ref.read(catalogRepositoryProvider).readCached();
    if (!ref.mounted) return;
    state = AsyncData(
      CatalogState(books, refreshError: state.value?.refreshError),
    );
  }

  void _prefetchCovers(List<LibraryBook> books) {
    unawaited(
      ref.read(coverRepositoryProvider).prefetch([
        for (final item in books) item.book,
      ]),
    );
  }
}
