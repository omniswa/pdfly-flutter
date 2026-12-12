import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/providers.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import 'catalog_controller.dart';

enum CatalogFilter {
  all(AppStrings.filterAll),
  reading(AppStrings.filterReading),
  downloaded(AppStrings.filterDownloaded),
  updates(AppStrings.filterUpdates);

  const CatalogFilter(this.label);

  final String label;

  bool accepts(LibraryBook item) => switch (this) {
    all => true,
    reading => (item.progress ?? 0) > 0 && item.progress! < 1,
    downloaded => item.download != null,
    updates => item.status == DownloadStatus.updateAvailable,
  };
}

enum CatalogSort {
  catalog(AppStrings.sortCatalog),
  title(AppStrings.sortTitle),
  author(AppStrings.sortAuthor);

  const CatalogSort(this.label);

  final String label;
}

@immutable
class CatalogQuery {
  const CatalogQuery({
    this.text = '',
    this.filter = CatalogFilter.all,
    this.sort = CatalogSort.catalog,
  });

  final String text;
  final CatalogFilter filter;
  final CatalogSort sort;
}

final catalogQueryProvider =
    NotifierProvider<CatalogQueryController, CatalogQuery>(
      CatalogQueryController.new,
    );

class CatalogQueryController extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  void search(String text) =>
      state = CatalogQuery(text: text, filter: state.filter, sort: state.sort);

  void select(CatalogFilter filter) =>
      state = CatalogQuery(text: state.text, filter: filter, sort: state.sort);

  void selectSort(CatalogSort sort) =>
      state = CatalogQuery(text: state.text, filter: state.filter, sort: sort);
}

final visibleBooksProvider = Provider<List<LibraryBook>>((ref) {
  final books = ref.watch(catalogControllerProvider).value?.books ?? const [];
  final query = ref.watch(catalogQueryProvider);
  final needle = query.text.trim().toLowerCase();
  final visible = [
    for (final item in books)
      if (query.filter.accepts(item) &&
          (needle.isEmpty ||
              item.book.title.toLowerCase().contains(needle) ||
              item.book.author.toLowerCase().contains(needle)))
        item,
  ];
  switch (query.sort) {
    case CatalogSort.catalog:
      break;
    case CatalogSort.title:
      visible.sort(
        (a, b) =>
            a.book.title.toLowerCase().compareTo(b.book.title.toLowerCase()),
      );
    case CatalogSort.author:
      visible.sort(
        (a, b) =>
            a.book.author.toLowerCase().compareTo(b.book.author.toLowerCase()),
      );
  }
  return visible;
});

final coverPathProvider = FutureProvider.autoDispose.family<String, Book>(
  (ref, book) => ref.watch(coverRepositoryProvider).cover(book),
);
