import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../constants/app_strings.dart';
import '../theme/app_theme.dart';

class BookTile extends StatelessWidget {
  const BookTile({
    super.key,
    required this.coverPath,
    required this.title,
    required this.subtitle,
    required this.caption,
    required this.semanticsLabel,
    required this.onTap,
    required this.onLongPress,
    this.progress,
    this.badge,
  });

  final String? coverPath;
  final String title;
  final String subtitle;
  final String caption;
  final String semanticsLabel;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final double? progress;
  final Widget? badge;

  static const double _radius = 4;
  static const int _decodeWidth = 600;
  static const Widget _placeholder = Center(
    child: Icon(Icons.menu_book_outlined, size: 40),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final path = coverPath;

    return Semantics(
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      label: semanticsLabel,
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
              if (path == null)
                _placeholder
              else
                Image.file(
                  File(path),
                  fit: BoxFit.cover,
                  cacheWidth: _decodeWidth,
                  errorBuilder: (_, _, _) => _placeholder,
                ),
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
              if (badge case final badge?)
                Positioned(top: 8, right: 8, child: badge),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(color: AppTheme.onScrim),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppTheme.onScrim),
                    ),
                    Text(
                      caption,
                      style: text.labelSmall?.copyWith(
                        color: AppTheme.onScrim.withValues(alpha: 0.7),
                      ),
                    ),
                    if (progress case final progress? when progress > 0) ...[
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
