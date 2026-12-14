import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/error_messages.dart';
import '../../../reader/presentation/screens/reader_screen.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import '../providers/catalog_controller.dart';
import '../providers/catalog_view_providers.dart';
import '../providers/download_controller.dart';
import '../widgets/book_card.dart';
import '../widgets/catalog_header.dart';
import '../widgets/continue_reading_card.dart';
import '../widgets/download_sheet.dart';
import '../widgets/drawer.dart';
import '../widgets/message_view.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

enum _UpdateChoice { update, openCurrent }

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  bool _opening = false;

  Future<void> _open(LibraryBook item) async {
    final id = item.book.id;
    if (_opening || ref.read(downloadControllerProvider) != null) return;
    _opening = true;
    try {
      var record = item.download;
      if (item.status == DownloadStatus.updateAvailable) {
        final choice = await _askUpdate();
        if (choice == null || !mounted) return;
        if (choice == _UpdateChoice.update) record = null;
      }

      final files = ref.read(bookFileRepositoryProvider);
      final existing = record == null ? null : await files.localPath(record);
      String? path = existing;
      if (path == null) {
        if (!mounted) return;
        final fresh = await _download(item.book);
        path = await files.localPath(fresh);
      }
      if (path == null ||
          !mounted ||
          !(ModalRoute.of(context)?.isCurrent ?? false)) {
        return;
      }
      unawaited(_pushReader(id, item, path));
    } on CancelledException {
      // The user cancelled in the sheet. An old copy, if any, is untouched.
    } on Exception catch (error) {
      _showError(error);
    } finally {
      _opening = false;
    }
  }

  Future<void> _pushReader(int id, LibraryBook item, String filePath) async {
    final readingStates = ref.read(readingStateRepositoryProvider);
    final catalog = ref.read(catalogControllerProvider.notifier);
    final downloads = ref.read(downloadControllerProvider.notifier);
    final redownload = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ReaderScreen(
          bookId: id,
          activityKey: 'catalog:$id',
          title: item.book.title,
          filePath: filePath,
          readingStates: readingStates,
          onClosed: catalog.reloadFromCache,
          onDiscard: () => downloads.remove(id),
          discardLabel: AppStrings.redownload,
        ),
      ),
    );
    if (redownload != true || !mounted) return;
    final books = ref.read(catalogControllerProvider).value?.books ?? const [];
    final fresh = books.where((b) => b.book.id == id).firstOrNull ?? item;
    unawaited(_open(fresh));
  }

  Future<DownloadRecord> _download(Book book) async {
    final navigator = Navigator.of(context);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => DownloadSheet(book: book),
      ),
    );
    try {
      return await ref.read(downloadControllerProvider.notifier).download(book);
    } finally {
      navigator.pop();
    }
  }

  Future<_UpdateChoice?> _askUpdate() => showModalBottomSheet<_UpdateChoice>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppStrings.updateTitle,
            style: Theme.of(sheet).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.download),
            title: const Text(AppStrings.updateNow),
            onTap: () => Navigator.pop(sheet, _UpdateChoice.update),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text(AppStrings.openCurrent),
            onTap: () => Navigator.pop(sheet, _UpdateChoice.openCurrent),
          ),
        ],
      ),
    ),
  );

  Future<void> _manage(LibraryBook item) async {
    if (item.download == null) return;
    final remove = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.delete_outline),
          title: const Text(AppStrings.removeDownload),
          subtitle: Text(item.book.title),
          onTap: () => Navigator.pop(sheet, true),
        ),
      ),
    );
    if (remove != true || !mounted) return;
    try {
      await ref.read(downloadControllerProvider.notifier).remove(item.book.id);
    } on Exception catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(describeError(error))));
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogControllerProvider);
    return Scaffold(
      appBar: const CatalogHeader(),
      drawer: const CatalogDrawer(),
      body: SafeArea(
        bottom: false,
        child: catalog.when(
          skipLoadingOnRefresh: false,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => MessageView(
            icon: Icons.cloud_off,
            message: describeError(error),
            actionLabel: AppStrings.retry,
            onAction: () => ref.invalidate(catalogControllerProvider),
          ),
          data: _library,
        ),
      ),
    );
  }

  Widget _library(CatalogState state) {
    final books = ref.watch(visibleBooksProvider);
    final filter = ref.watch(catalogQueryProvider).filter;
    final lastOpened = _lastOpenedBook(state.books);
    return RefreshIndicator(
      onRefresh: ref.read(catalogControllerProvider.notifier).refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (state.refreshError != null)
            const SliverToBoxAdapter(child: _OfflineBanner()),
          if (filter == CatalogFilter.all && lastOpened != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              sliver: SliverToBoxAdapter(
                child: Consumer(
                  builder: (_, ref, _) => ContinueReadingCard(
                    title: lastOpened.book.title,
                    subtitle: lastOpened.book.author,
                    coverPath: ref
                        .watch(coverPathProvider(lastOpened.book))
                        .value,
                    progress: lastOpened.progress,
                    onTap: () => _open(lastOpened),
                  ),
                ),
              ),
            ),
          if (books.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: MessageView(
                icon: Icons.search_off,
                message: state.books.isEmpty
                    ? AppStrings.emptyCatalog
                    : AppStrings.noMatches,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                24 + MediaQuery.paddingOf(context).bottom,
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
                  final item = books[index];
                  return BookCard(
                    key: ValueKey(item.book.id),
                    item: item,
                    onTap: () => _open(item),
                    onLongPress: () => _manage(item),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  LibraryBook? _lastOpenedBook(List<LibraryBook> books) {
    LibraryBook? lastOpened;
    for (final item in books) {
      final lastReadAt = item.lastReadAt;
      final currentReadAt = lastOpened?.lastReadAt;
      if (lastReadAt != null &&
          (currentReadAt == null || lastReadAt.isAfter(currentReadAt))) {
        lastOpened = item;
      }
    }
    if ((lastOpened?.progress ?? 0) >= 1) return null;
    return lastOpened;
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              AppStrings.offlineBanner,
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
