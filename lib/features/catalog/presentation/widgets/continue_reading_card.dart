import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/library_book.dart';
import '../providers/catalog_view_providers.dart';

class ContinueReadingCard extends ConsumerWidget {
  const ContinueReadingCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final LibraryBook item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = item.progress?.clamp(0.0, 1.0).toDouble();
    final coverPath = ref.watch(coverPathProvider(item.book)).value;

    return Semantics(
      button: true,
      label: '${AppStrings.continueReading}: ${item.book.title}',
      child: Material(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 84,
                    height: 122,
                    child: coverPath == null
                        ? ColoredBox(
                            color: colors.surfaceContainerHighest,
                            child: Icon(
                              Icons.menu_book_outlined,
                              color: colors.onSurfaceVariant,
                              size: 36,
                            ),
                          )
                        : Image.file(
                            File(coverPath),
                            fit: BoxFit.cover,
                            cacheWidth: 400,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: colors.surfaceContainerHighest,
                              child: Icon(
                                Icons.menu_book_outlined,
                                color: colors.onSurfaceVariant,
                                size: 36,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.lastOpened,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.book.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (progress != null) ...[
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 4,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            colors.onPrimaryContainer,
                          ),
                          backgroundColor: colors.inversePrimary,
                          semanticsLabel: AppStrings.percent(progress),
                        ),
                        const SizedBox(height: 8),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onTap,
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: Text(AppStrings.continueButton),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
