import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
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

  static const double _radius = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = item.book;
    final active = ref.watch(
      downloadControllerProvider.select((d) => d?.bookId == book.id ? d : null),
    );
    final isDownloading = active != null;
    final fraction = active?.fraction;
    final text = Theme.of(context).textTheme;
    final badge = StatusBadge(
      status: item.status,
      isDownloading: isDownloading,
      fraction: fraction,
    );

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      label: AppStrings.bookLabel(book.title, book.author, badge.label),
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(_radius),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _Cover(item: item),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.4, 1],
                    colors: [Colors.transparent, AppTheme.scrim],
                  ),
                ),
              ),
              Positioned(top: 8, right: 8, child: badge),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(color: AppTheme.onScrim),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppTheme.onScrim),
                    ),
                    Text(
                      _formatBookDate(book.date),
                      style: text.labelSmall?.copyWith(
                        color: AppTheme.onScrim.withValues(alpha: 0.7),
                      ),
                    ),
                    if (item.progress case final progress?
                        when progress > 0) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        semanticsLabel: AppStrings.percent(progress),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatBookDate(String date) {
  final parsed = DateTime.tryParse(date);
  if (parsed == null) return date;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
}

class _Cover extends ConsumerWidget {
  const _Cover({required this.item});

  final LibraryBook item;

  static const int _decodeWidth = 600;
  static const Widget _placeholder = Center(
    child: Icon(Icons.menu_book_outlined, size: 40),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(coverPathProvider(item.book)).value;
    if (path == null) return _placeholder;
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: _decodeWidth,
      errorBuilder: (_, _, _) => _placeholder,
    );
  }
}
