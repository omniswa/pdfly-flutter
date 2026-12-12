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

enum _CatalogMenuAction { newest, oldest, title, author, lastRead }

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
      elevation: 2,
      forceMaterialTransparency: false,
      titleSpacing: 0,
      title: Row(
        children: [
          if (_searchOpen)
            Expanded(
              child: SearchBar(
                controller: _search,
                focusNode: _searchFocus,
                hintText: AppStrings.searchHint,
                backgroundColor: WidgetStatePropertyAll(Colors.transparent),
                constraints: BoxConstraints(maxHeight: kToolbarHeight),
                elevation: const WidgetStatePropertyAll(0),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 0),
                ),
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
            Row(
              children: [
                Icon(Icons.local_library_outlined),
                SizedBox(width: 8),
                const Text("Library"),
              ],
            ),
            const Spacer(),
            IconButton(
              tooltip: AppStrings.openSearch,
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
          ],
          PopupMenuButton<_CatalogMenuAction>(
            menuPadding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 160),
            tooltip: AppStrings.sortBy,
            icon: const Icon(Icons.sort),
            onSelected: (action) {
              switch (action) {
                case _CatalogMenuAction.newest:
                  controller.selectSort(CatalogSort.newest);
                case _CatalogMenuAction.oldest:
                  controller.selectSort(CatalogSort.oldest);
                case _CatalogMenuAction.lastRead:
                  controller.selectSort(CatalogSort.lastRead);
                case _CatalogMenuAction.author:
                  controller.selectSort(CatalogSort.author);
                case _CatalogMenuAction.title:
                  controller.selectSort(CatalogSort.title);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<_CatalogMenuAction>(
                enabled: false,
                child: Text(
                  AppStrings.sortBy,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              _menuItem(
                CatalogSort.newest.label,
                _CatalogMenuAction.newest,
                query.sort == CatalogSort.newest,
              ),
              _menuItem(
                CatalogSort.oldest.label,
                _CatalogMenuAction.oldest,
                query.sort == CatalogSort.oldest,
              ),
              _menuItem(
                CatalogSort.lastRead.label,
                _CatalogMenuAction.lastRead,
                query.sort == CatalogSort.lastRead,
              ),
              _menuItem(
                CatalogSort.author.label,
                _CatalogMenuAction.author,
                query.sort == CatalogSort.author,
              ),
              _menuItem(
                CatalogSort.title.label,
                _CatalogMenuAction.title,
                query.sort == CatalogSort.title,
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
