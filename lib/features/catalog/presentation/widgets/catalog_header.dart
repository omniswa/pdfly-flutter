import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../providers/catalog_view_providers.dart';

class CatalogHeader extends ConsumerStatefulWidget
    implements PreferredSizeWidget {
  const CatalogHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  ConsumerState<CatalogHeader> createState() => _CatalogHeaderState();
}

enum _CatalogMenuAction {
  filterAll,
  filterReading,
  filterDownloaded,
  filterUpdates,
  sortCatalog,
  sortTitle,
  sortAuthor,
}

class _CatalogHeaderState extends ConsumerState<CatalogHeader> {
  late final TextEditingController _search = TextEditingController(
    text: ref.read(catalogQueryProvider).text,
  );
  late final FocusNode _searchFocus = FocusNode();
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _searchOpen = ref.read(catalogQueryProvider).text.isNotEmpty;
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    _search.clear();
    ref.read(catalogQueryProvider.notifier).search('');
    setState(() => _searchOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(catalogQueryProvider);
    final theme = Theme.of(context);
    final controller = ref.read(catalogQueryProvider.notifier);
    return AppBar(
      titleSpacing: 0,
      title: Row(
        children: [
          if (_searchOpen)
            Expanded(
              child: SearchBar(
                controller: _search,
                focusNode: _searchFocus,
                hintText: AppStrings.searchHint,
                constraints: const BoxConstraints(minWidth: 0, minHeight: 44),
                elevation: const WidgetStatePropertyAll(0),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 12),
                ),
                leading: const Icon(Icons.search),
                trailing: [
                  IconButton(
                    tooltip: AppStrings.closeSearch,
                    icon: const Icon(Icons.close),
                    onPressed: _closeSearch,
                  ),
                ],
                onChanged: controller.search,
              ),
            )
          else ...[
            const Text(AppStrings.appTitle),
            const Spacer(),
            IconButton(
              tooltip: AppStrings.openSearch,
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
          ],
          PopupMenuButton<_CatalogMenuAction>(
            constraints: BoxConstraints(minWidth: 160),
            tooltip: AppStrings.filterSort,
            icon: const Icon(Icons.tune),
            onSelected: (action) {
              switch (action) {
                case _CatalogMenuAction.filterAll:
                  controller.select(CatalogFilter.all);
                case _CatalogMenuAction.filterReading:
                  controller.select(CatalogFilter.reading);
                case _CatalogMenuAction.filterDownloaded:
                  controller.select(CatalogFilter.downloaded);
                case _CatalogMenuAction.filterUpdates:
                  controller.select(CatalogFilter.updates);
                case _CatalogMenuAction.sortCatalog:
                  controller.selectSort(CatalogSort.catalog);
                case _CatalogMenuAction.sortTitle:
                  controller.selectSort(CatalogSort.title);
                case _CatalogMenuAction.sortAuthor:
                  controller.selectSort(CatalogSort.author);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<_CatalogMenuAction>(
                enabled: false,
                child: Text(
                  AppStrings.filterBy,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              _menuItem(
                AppStrings.filterAll,
                _CatalogMenuAction.filterAll,
                query.filter == CatalogFilter.all,
              ),
              _menuItem(
                AppStrings.filterReading,
                _CatalogMenuAction.filterReading,
                query.filter == CatalogFilter.reading,
              ),
              _menuItem(
                AppStrings.filterDownloaded,
                _CatalogMenuAction.filterDownloaded,
                query.filter == CatalogFilter.downloaded,
              ),
              _menuItem(
                AppStrings.filterUpdates,
                _CatalogMenuAction.filterUpdates,
                query.filter == CatalogFilter.updates,
              ),
              const PopupMenuDivider(),
              PopupMenuItem<_CatalogMenuAction>(
                enabled: false,
                child: Text(
                  AppStrings.sortBy,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              _menuItem(
                CatalogSort.catalog.label,
                _CatalogMenuAction.sortCatalog,
                query.sort == CatalogSort.catalog,
              ),
              _menuItem(
                CatalogSort.title.label,
                _CatalogMenuAction.sortTitle,
                query.sort == CatalogSort.title,
              ),
              _menuItem(
                CatalogSort.author.label,
                _CatalogMenuAction.sortAuthor,
                query.sort == CatalogSort.author,
              ),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<_CatalogMenuAction> _menuItem(
    String label,
    _CatalogMenuAction action,
    bool selected,
  ) => PopupMenuItem(
    value: action,
    child: Row(
      children: [
        Expanded(child: Text(label)),
        if (selected) const Icon(Icons.check, size: 18),
      ],
    ),
  );
}
