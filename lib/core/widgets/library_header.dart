import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';

class LibraryHeader<T> extends StatefulWidget implements PreferredSizeWidget {
  const LibraryHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.searchHint,
    required this.searchText,
    required this.onSearch,
    required this.sortOptions,
    required this.selectedSort,
    required this.sortLabel,
    required this.onSort,
  });

  final IconData icon;
  final String title;
  final String searchHint;
  final String searchText;
  final ValueChanged<String> onSearch;
  final List<T> sortOptions;
  final T selectedSort;
  final String Function(T sort) sortLabel;
  final ValueChanged<T> onSort;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<LibraryHeader<T>> createState() => _LibraryHeaderState<T>();
}

class _LibraryHeaderState<T> extends State<LibraryHeader<T>> {
  late final TextEditingController _search = TextEditingController(
    text: widget.searchText,
  );
  final FocusNode _searchFocus = FocusNode();
  late bool _searchOpen = widget.searchText.isNotEmpty;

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
    widget.onSearch('');
    setState(() => _searchOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                hintText: widget.searchHint,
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
                onChanged: widget.onSearch,
              ),
            )
          else ...[
            Icon(widget.icon),
            const SizedBox(width: 8),
            Text(widget.title),
            const Spacer(),
            IconButton(
              tooltip: AppStrings.openSearch,
              icon: const Icon(Icons.search),
              onPressed: _openSearch,
            ),
          ],
          PopupMenuButton<T>(
            menuPadding: EdgeInsets.zero,
            elevation: 2,
            constraints: const BoxConstraints(minWidth: 160),
            tooltip: AppStrings.sortBy,
            icon: const Icon(Icons.sort),
            onSelected: widget.onSort,
            itemBuilder: (context) => [
              PopupMenuItem<T>(
                enabled: false,
                child: Text(
                  AppStrings.sortBy,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              for (final sort in widget.sortOptions)
                PopupMenuItem<T>(
                  value: sort,
                  child: Row(
                    children: [
                      Expanded(child: Text(widget.sortLabel(sort))),
                      if (widget.selectedSort == sort)
                        const Icon(Icons.check, size: 18),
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
