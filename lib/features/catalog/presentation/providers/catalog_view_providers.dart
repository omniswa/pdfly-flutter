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
  finished(AppStrings.filterFinished),
  downloaded(AppStrings.filterDownloaded),
  updates(AppStrings.filterUpdates);

  const CatalogFilter(this.label);

  final String label;

  bool accepts(LibraryBook item) => switch (this) {
    all => true,
    reading => (item.progress ?? 0) > 0 && item.progress! < 1,
    finished => (item.progress ?? 0) >= 1,
    downloaded => item.download != null,
    updates => item.status == DownloadStatus.updateAvailable,
  };
}

enum CatalogSort {
  newest(AppStrings.sortNewest),
  oldest(AppStrings.sortOldest),
  lastRead(AppStrings.sortLastRead),
  author(AppStrings.sortAuthor),
  title(AppStrings.sortTitle);

  const CatalogSort(this.label);

  final String label;
}

@immutable
class CatalogQuery {
  const CatalogQuery({
    this.text = '',
    this.filter = CatalogFilter.all,
    this.sort = CatalogSort.newest,
  });

  final String text;
  final CatalogFilter filter;
  final CatalogSort sort;

  CatalogQuery copyWith({
    String? text,
    CatalogFilter? filter,
    CatalogSort? sort,
  }) => CatalogQuery(
    text: text ?? this.text,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
  );
}

final catalogQueryProvider =
    NotifierProvider<CatalogQueryController, CatalogQuery>(
      CatalogQueryController.new,
    );

class CatalogQueryController extends Notifier<CatalogQuery> {
  @override
  CatalogQuery build() => const CatalogQuery();

  void search(String text) => state = state.copyWith(text: text);

  void select(CatalogFilter filter) => state = state.copyWith(filter: filter);

  void selectSort(CatalogSort sort) => state = state.copyWith(sort: sort);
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
  final dates = {
    for (final item in visible) item.book.id: DateTime.tryParse(item.book.date),
  };
  visible.sort((a, b) => _compare(a, b, query.sort, dates));
  return visible;
});

int _compare(
  LibraryBook a,
  LibraryBook b,
  CatalogSort sort,
  Map<int, DateTime?> dates,
) {
  final primary = switch (sort) {
    CatalogSort.newest => _compareDates(
      dates[a.book.id],
      dates[b.book.id],
      newestFirst: true,
    ),
    CatalogSort.oldest => _compareDates(
      dates[a.book.id],
      dates[b.book.id],
      newestFirst: false,
    ),
    CatalogSort.lastRead => _compareDates(
      a.lastReadAt,
      b.lastReadAt,
      newestFirst: true,
    ),
    CatalogSort.author => _compareText(a.book.author, b.book.author),
    CatalogSort.title => _compareText(a.book.title, b.book.title),
  };
  if (primary != 0) return primary;
  final byTitle = _compareText(a.book.title, b.book.title);
  return byTitle != 0 ? byTitle : a.book.id.compareTo(b.book.id);
}

int _compareText(String a, String b) =>
    a.toLowerCase().compareTo(b.toLowerCase());

int _compareDates(DateTime? a, DateTime? b, {required bool newestFirst}) {
  if (a == null) return b == null ? 0 : 1;
  if (b == null) return -1;
  return newestFirst ? b.compareTo(a) : a.compareTo(b);
}

final coverPathProvider = FutureProvider.autoDispose.family<String, Book>(
  (ref, book) => ref.watch(coverRepositoryProvider).cover(book),
);
