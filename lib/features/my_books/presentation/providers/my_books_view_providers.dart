import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/my_book.dart';
import 'my_books_controller.dart';

enum MyBooksSort {
  newest(AppStrings.sortNewest),
  oldest(AppStrings.sortOldest),
  lastRead(AppStrings.sortLastRead),
  title(AppStrings.sortTitle);

  const MyBooksSort(this.label);

  final String label;
}

@immutable
class MyBooksQuery {
  const MyBooksQuery({this.text = '', this.sort = MyBooksSort.newest});

  final String text;
  final MyBooksSort sort;

  MyBooksQuery copyWith({String? text, MyBooksSort? sort}) =>
      MyBooksQuery(text: text ?? this.text, sort: sort ?? this.sort);
}

final myBooksQueryProvider =
    NotifierProvider<MyBooksQueryController, MyBooksQuery>(
      MyBooksQueryController.new,
    );

class MyBooksQueryController extends Notifier<MyBooksQuery> {
  @override
  MyBooksQuery build() => const MyBooksQuery();

  void search(String text) => state = state.copyWith(text: text);

  void selectSort(MyBooksSort sort) => state = state.copyWith(sort: sort);
}

final visibleMyBooksProvider = Provider<List<MyBook>>((ref) {
  final books = ref.watch(myBooksControllerProvider).value ?? const <MyBook>[];
  return filterAndSort(books, ref.watch(myBooksQueryProvider));
});

List<MyBook> filterAndSort(List<MyBook> books, MyBooksQuery query) {
  final needle = query.text.trim().toLowerCase();
  return [
    for (final book in books)
      if (needle.isEmpty || book.title.toLowerCase().contains(needle)) book,
  ]..sort((a, b) => _compare(a, b, query.sort));
}

int _compare(MyBook a, MyBook b, MyBooksSort sort) {
  final primary = switch (sort) {
    MyBooksSort.newest => b.addedAt.compareTo(a.addedAt),
    MyBooksSort.oldest => a.addedAt.compareTo(b.addedAt),
    MyBooksSort.lastRead => _compareLastRead(a.lastReadAt, b.lastReadAt),
    MyBooksSort.title => 0,
  };
  if (primary != 0) return primary;
  final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
  return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
}

int _compareLastRead(DateTime? a, DateTime? b) {
  if (a == null) return b == null ? 0 : 1;
  if (b == null) return -1;
  return b.compareTo(a);
}
