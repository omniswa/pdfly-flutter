import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../my_books/presentation/screens/my_books_screen.dart';
import '../../../reading_stats/reading_stats.dart';
import '../providers/catalog_controller.dart';
import '../providers/catalog_view_providers.dart';
import '../providers/download_controller.dart';
import '../providers/storage_summary.dart';

class CatalogDrawer extends ConsumerWidget {
  const CatalogDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(storageSummaryProvider);
    final count = summary.value?.count ?? 0;
    final filter = ref.watch(catalogQueryProvider).filter;
    final queryController = ref.read(catalogQueryProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: SafeArea(
        child: ListTileTheme(
          data: ListTileThemeData(iconColor: colorScheme.onSurfaceVariant),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 0, 10),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_library_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 20),
                    Text(
                      AppStrings.appTitle,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight(600)),
                    ),
                  ],
                ),
              ),
              const Divider(),
              for (final option in CatalogFilter.values)
                ListTile(
                  leading: Icon(switch (option) {
                    CatalogFilter.all => Icons.library_books_outlined,
                    CatalogFilter.reading => Icons.auto_stories_outlined,
                    CatalogFilter.finished => Icons.check_circle_outline,
                    CatalogFilter.downloaded => Icons.cloud_download_outlined,
                    CatalogFilter.updates => Icons.update,
                  }),
                  title: Text(option.label),
                  selected: filter == option,
                  onTap: () {
                    queryController.select(option);
                    Navigator.pop(context);
                  },
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.shelves),
                title: const Text(AppStrings.myBooks),
                onTap: () {
                  Navigator.of(context)
                    ..pop()
                    ..push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MyBooksScreen(),
                      ),
                    );
                },
                trailing: const Icon(Icons.chevron_right_outlined),
              ),
              const Divider(),
              const ReadingStatsDrawerTile(),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text(AppStrings.storageTitle),
                subtitle: Text(
                  summary.when(
                    skipLoadingOnReload: true,
                    data: (s) => AppStrings.storageSummary(
                      s.count,
                      formatBytes(s.bytes),
                    ),
                    loading: () => '…',
                    error: (_, _) => AppStrings.errorStorage,
                  ),
                ),
              ),
              ListTile(
                enabled: count > 0,
                leading: const Icon(Icons.delete_sweep_outlined),
                title: const Text(AppStrings.removeAllDownloads),
                onTap: () => _removeAll(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.more_horiz),
                title: const Text(AppStrings.moreOptions),
                onTap: () => _showMoreOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showMoreOptions(BuildContext context) async {
    final option = await showModalBottomSheet<_MoreOption>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  AppStrings.moreOptionsTitle,
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
              ),
              SizedBox(height: 16),
              for (final option in _MoreOption.values)
                ListTile(
                  leading: Icon(option.icon),
                  title: Text(option.label),
                  onTap: () => Navigator.pop(sheet, option),
                ),
            ],
          ),
        ),
      ),
    );
    if (option == null || !context.mounted) return;

    Navigator.of(context)
      ..pop()
      ..push(
        MaterialPageRoute<void>(
          builder: (_) => _MoreOptionPlaceholderScreen(title: option.label),
        ),
      );
  }

  Future<void> _removeAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.removeAllTitle,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(AppStrings.removeAllBody),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(sheet, false),
                    child: const Text(AppStrings.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheet, true),
                    child: const Text(AppStrings.remove),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(downloadControllerProvider.notifier);
    final books = ref.read(catalogControllerProvider).value?.books ?? const [];
    final ids = [
      for (final b in books)
        if (b.download != null) b.book.id,
    ];
    try {
      await controller.removeMany(ids);
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
    if (context.mounted) Navigator.pop(context);
  }
}

enum _MoreOption {
  settings(AppStrings.settings, Icons.settings_outlined),
  help(AppStrings.helpFeedback, Icons.help_outline),
  about(AppStrings.about, Icons.info_outline);

  const _MoreOption(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _MoreOptionPlaceholderScreen extends StatelessWidget {
  const _MoreOptionPlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: const Center(child: Text(AppStrings.comingSoon)),
  );
}
