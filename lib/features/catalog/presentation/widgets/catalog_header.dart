import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/library_header.dart';
import '../providers/catalog_view_providers.dart';

class CatalogHeader extends ConsumerWidget implements PreferredSizeWidget {
  const CatalogHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(catalogQueryProvider);
    final controller = ref.read(catalogQueryProvider.notifier);

    return LibraryHeader<CatalogSort>(
      icon: Icons.local_library_outlined,
      title: AppStrings.library,
      searchHint: AppStrings.searchHint,
      searchText: query.text,
      onSearch: controller.search,
      sortOptions: CatalogSort.values,
      selectedSort: query.sort,
      sortLabel: (sort) => sort.label,
      onSort: controller.selectSort,
    );
  }
}
