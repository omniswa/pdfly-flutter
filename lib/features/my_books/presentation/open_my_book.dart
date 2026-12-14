import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/di/providers.dart';
import '../../reader/presentation/screens/reader_screen.dart';
import '../domain/entities/my_book.dart';
import 'providers/my_books_controller.dart';

Route<bool> myBookReaderRoute(WidgetRef ref, MyBook book) {
  final library = ref.read(myBooksControllerProvider.notifier);
  final readingStates = ref.read(myReadingStateRepositoryProvider);
  return MaterialPageRoute<bool>(
    builder: (_) => ReaderScreen(
      bookId: book.id,
      activityKey: 'mine:${book.id}:${book.addedAt.millisecondsSinceEpoch}',
      title: book.title,
      filePath: book.filePath,
      readingStates: readingStates,
      onClosed: library.reload,
      onDiscard: () => library.delete(book.id),
      discardLabel: AppStrings.removeFromMyBooks,
    ),
  );
}
