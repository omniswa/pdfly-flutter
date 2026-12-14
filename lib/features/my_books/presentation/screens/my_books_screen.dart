import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/error/error_messages.dart';
import '../../../../core/widgets/library_header.dart';
import '../../../catalog/presentation/widgets/continue_reading_card.dart';
import '../../../catalog/presentation/widgets/message_view.dart';
import '../../../reader/presentation/screens/reader_screen.dart';
import '../../domain/entities/my_book.dart';
import '../../domain/entities/pdf_import.dart';
import '../providers/import_controller.dart';
import '../providers/my_books_controller.dart';
import '../providers/my_books_view_providers.dart';
import '../widgets/my_book_card.dart';
import '../widgets/rename_dialog.dart';

class MyBooksScreen extends ConsumerStatefulWidget {
  const MyBooksScreen({super.key});

  @override
  ConsumerState<MyBooksScreen> createState() => _MyBooksScreenState();
}

enum _BookAction { rename, remove }

class _MyBooksScreenState extends ConsumerState<MyBooksScreen> {
  static const double _fabClearance = 96;

  bool _opening = false;

  Future<void> _import() async {
    try {
      final summary = await ref
          .read(importControllerProvider.notifier)
          .importFromDevice();
      if (summary == null || summary.isEmpty) return;
      _showMessage(_describeImport(summary));
    } on Exception catch (error) {
      _showMessage(describeError(error));
    }
  }

  String _describeImport(ImportSummary summary) => [
    for (final outcome in ImportOutcome.values)
      if (summary[outcome] case final count?)
        switch (outcome) {
          ImportOutcome.imported => AppStrings.importedCount(count),
          ImportOutcome.duplicate => AppStrings.duplicateCount(count),
          ImportOutcome.invalid => AppStrings.invalidCount(count),
          ImportOutcome.passwordProtected => AppStrings.protectedCount(count),
          ImportOutcome.failed => AppStrings.failedCount(count),
        },
  ].join(' · ');

  Future<void> _open(MyBook book) async {
    if (_opening) return;
    _opening = true;
    try {
      final library = ref.read(myBooksControllerProvider.notifier);
      if (!await File(book.filePath).exists()) {
        await library.delete(book.id);
        _showMessage(AppStrings.fileMissing);
        return;
      }
      if (!mounted) return;
      final readingStates = ref.read(myReadingStateRepositoryProvider);
      unawaited(
        Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => ReaderScreen(
              bookId: book.id,
              activityKey:
                  'mine:${book.id}:${book.addedAt.millisecondsSinceEpoch}',
              title: book.title,
              filePath: book.filePath,
              readingStates: readingStates,
              onClosed: library.reload,
              onDiscard: () => library.delete(book.id),
              discardLabel: AppStrings.removeFromMyBooks,
            ),
          ),
        ),
      );
    } on Exception catch (error) {
      _showMessage(describeError(error));
    } finally {
      _opening = false;
    }
  }

  Future<void> _manage(MyBook book) async {
    final action = await showModalBottomSheet<_BookAction>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline),
              title: const Text(AppStrings.rename),
              subtitle: Text(
                book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => Navigator.pop(sheet, _BookAction.rename),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text(AppStrings.removeFromMyBooks),
              onTap: () => Navigator.pop(sheet, _BookAction.remove),
            ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _BookAction.rename:
        await _rename(book);
      case _BookAction.remove:
        await _remove(book);
    }
  }

  Future<void> _rename(MyBook book) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => RenameDialog(initialTitle: book.title),
    );
    if (title == null || !mounted) return;
    try {
      await ref.read(myBooksControllerProvider.notifier).rename(book.id, title);
    } on Exception catch (error) {
      _showMessage(describeError(error));
    }
  }

  Future<void> _remove(MyBook book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(AppStrings.removeMyBookTitle),
        content: Text(AppStrings.removeMyBookBody(book.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text(AppStrings.remove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(myBooksControllerProvider.notifier).delete(book.id);
    } on Exception catch (error) {
      _showMessage(describeError(error));
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(myBooksControllerProvider);
    final importing = ref.watch(importControllerProvider);
    final query = ref.watch(myBooksQueryProvider);
    final queryController = ref.read(myBooksQueryProvider.notifier);

    return Scaffold(
      appBar: LibraryHeader<MyBooksSort>(
        icon: Icons.shelves,
        title: AppStrings.myBooks,
        searchHint: AppStrings.searchMyBooksHint,
        searchText: query.text,
        onSearch: queryController.search,
        sortOptions: MyBooksSort.values,
        selectedSort: query.sort,
        sortLabel: (sort) => sort.label,
        onSort: queryController.selectSort,
      ),
      floatingActionButton: library.hasValue
          ? _ImportButton(progress: importing, onPressed: _import)
          : null,
      body: SafeArea(
        bottom: false,
        child: library.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => MessageView(
            icon: Icons.error_outline,
            message: describeError(error),
            actionLabel: AppStrings.retry,
            onAction: () => ref.invalidate(myBooksControllerProvider),
          ),
          data: _grid,
        ),
      ),
    );
  }

  Widget _grid(List<MyBook> all) {
    if (all.isEmpty) {
      return const MessageView(
        icon: Icons.upload_file_outlined,
        message: AppStrings.emptyMyBooks,
      );
    }
    final books = ref.watch(visibleMyBooksProvider);
    final searching = ref.watch(myBooksQueryProvider).text.trim().isNotEmpty;
    final lastOpened = searching ? null : _lastOpened(all);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (lastOpened != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: ContinueReadingCard(
                title: lastOpened.title,
                coverPath: lastOpened.coverPath,
                progress: lastOpened.progress,
                onTap: () => _open(lastOpened),
              ),
            ),
          ),
        if (books.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(
              icon: Icons.search_off,
              message: AppStrings.noMatches,
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              _fabClearance + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                childAspectRatio: 0.64,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: books.length,
              itemBuilder: (_, index) {
                final book = books[index];
                return MyBookCard(
                  key: ValueKey(book.id),
                  book: book,
                  onTap: () => _open(book),
                  onLongPress: () => _manage(book),
                );
              },
            ),
          ),
      ],
    );
  }

  MyBook? _lastOpened(List<MyBook> books) {
    MyBook? last;
    for (final book in books) {
      final readAt = book.lastReadAt;
      final current = last?.lastReadAt;
      if (readAt != null && (current == null || readAt.isAfter(current))) {
        last = book;
      }
    }
    return (last?.progress ?? 0) >= 1 ? null : last;
  }
}

class _ImportButton extends StatelessWidget {
  const _ImportButton({required this.progress, required this.onPressed});

  final ImportProgress? progress;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final active = progress;
    return FloatingActionButton.extended(
      onPressed: active == null ? onPressed : null,
      icon: active == null
          ? const Icon(Icons.add)
          : const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
      label: Text(
        active == null || active.total == 0
            ? AppStrings.importPdf
            : AppStrings.importing(active.current, active.total),
      ),
    );
  }
}
