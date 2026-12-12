import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/library_book.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    required this.isDownloading,
    this.fraction,
  });

  final DownloadStatus status;
  final bool isDownloading;
  final double? fraction;

  String get label {
    if (isDownloading) {
      return fraction == null
          ? AppStrings.badgeDownloading
          : AppStrings.percent(fraction!);
    }
    return switch (status) {
      DownloadStatus.notDownloaded => AppStrings.badgeNotDownloaded,
      DownloadStatus.downloaded => AppStrings.badgeDownloaded,
      DownloadStatus.updateAvailable => AppStrings.badgeUpdate,
    };
  }

  IconData get _icon => switch (status) {
    DownloadStatus.notDownloaded => Icons.cloud_download_outlined,
    DownloadStatus.downloaded => Icons.offline_pin,
    DownloadStatus.updateAvailable => Icons.update,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlight =
        status == DownloadStatus.updateAvailable && !isDownloading;
    final foreground = highlight ? scheme.onPrimary : scheme.onSurface;
    final showText = isDownloading || highlight;

    return Tooltip(
      message: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: (highlight ? scheme.primary : scheme.surface).withValues(
            alpha: 0.92,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isDownloading)
                SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    value: fraction,
                    strokeWidth: 2,
                  ),
                )
              else
                Icon(_icon, size: 16, color: foreground),
              if (showText) ...[
                const SizedBox(width: 6),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: foreground),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
