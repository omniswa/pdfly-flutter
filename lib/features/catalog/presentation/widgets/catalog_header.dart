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
                backgroundColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
                constraints: const BoxConstraints(maxHeight: kToolbarHeight),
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
            const Icon(Icons.local_library_outlined),
            const SizedBox(width: 8),
            const Text(AppStrings.library),
            const Spacer(),
            IconButton(
              tooltip: AppStrings.openSearch,
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
          ],
          PopupMenuButton<CatalogSort>(
            menuPadding: EdgeInsets.zero,
            elevation: 2,
            constraints: const BoxConstraints(minWidth: 160),
            tooltip: AppStrings.sortBy,
            icon: const Icon(Icons.sort),
            onSelected: controller.selectSort,
            itemBuilder: (context) => [
              PopupMenuItem<CatalogSort>(
                enabled: false,
                child: Text(
                  AppStrings.sortBy,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              for (final sort in CatalogSort.values)
                PopupMenuItem<CatalogSort>(
                  value: sort,
                  child: Row(
                    children: [
                      Expanded(child: Text(sort.label)),
                      if (query.sort == sort) const Icon(Icons.check, size: 18),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
