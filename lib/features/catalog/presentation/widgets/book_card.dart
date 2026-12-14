import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/book_tile.dart';
import '../../domain/entities/library_book.dart';
import '../providers/catalog_view_providers.dart';
import '../providers/download_controller.dart';
import 'status_badge.dart';

class BookCard extends ConsumerWidget {
  const BookCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
  });

  final LibraryBook item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = item.book;
    final active = ref.watch(
      downloadControllerProvider.select((d) => d?.bookId == book.id ? d : null),
    );
    final badge = StatusBadge(
      status: item.status,
      isDownloading: active != null,
      fraction: active?.fraction,
    );

    return BookTile(
      coverPath: ref.watch(coverPathProvider(book)).value,
      title: book.title,
      subtitle: book.author,
      caption: _formatBookDate(book.date),
      progress: item.progress,
      badge: badge,
      semanticsLabel: AppStrings.bookLabel(
        book.title,
        book.author,
        badge.label,
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

String _formatBookDate(String date) {
  final parsed = DateTime.tryParse(date);
  return parsed == null ? date : formatDate(parsed);
}
