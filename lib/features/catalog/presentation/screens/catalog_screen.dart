import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/error/error_messages.dart';
import '../../../reader/presentation/screens/reader_screen.dart';
import '../../domain/entities/library_book.dart';
import '../providers/catalog_controller.dart';
import '../providers/catalog_view_providers.dart';
import '../providers/download_controller.dart';
import '../widgets/book_card.dart';
import '../widgets/catalog_header.dart';
import '../widgets/drawer.dart';
import '../widgets/message_view.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

enum _UpdateChoice { update, openCurrent }

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  /// Ignores repeated taps while a tap is still being resolved.
  final Set<int> _busy = {};

  Future<void> _open(LibraryBook item) async {
    final id = item.book.id;
    if (ref.read(downloadControllerProvider).containsKey(id) || !_busy.add(id)) return;
    try {
      var record = item.download;
      if (item.status == DownloadStatus.updateAvailable) {
        final choice = await _askUpdate();
        if (choice == null || !mounted) return;
        if (choice == _UpdateChoice.update) record = null;
      }

      final files = ref.read(bookFileRepositoryProvider);
      var path = record == null ? null : await files.localPath(record);
      if (path == null) {
        if (!mounted) return;
        final fresh = await ref.read(downloadControllerProvider.notifier).download(item.book);
        path = await files.localPath(fresh);
      }
      // Do not pull the user away if they moved on while the file downloaded.
      if (path == null || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReaderScreen(bookId: id, title: item.book.title, filePath: path!),
          ),
        ),
      );
    } on Exception catch (error) {
      _showError(error);
    } finally {
      _busy.remove(id);
    }
  }

  Future<_UpdateChoice?> _askUpdate() => showModalBottomSheet<_UpdateChoice>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppStrings.updateTitle, style: Theme.of(sheet).textTheme.titleMedium),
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
    return RefreshIndicator(
      onRefresh: () {
        // Lets covers that failed while offline try again.
        ref.invalidate(coverPathProvider);
        return ref.read(catalogControllerProvider.notifier).refresh();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          if (state.refreshError != null) const SliverToBoxAdapter(child: _OfflineBanner()),
          if (books.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: MessageView(
                icon: Icons.search_off,
                message: state.books.isEmpty ? AppStrings.emptyCatalog : AppStrings.noMatches,
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.paddingOf(context).bottom),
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
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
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
