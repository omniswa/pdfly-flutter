import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/book.dart';
import '../providers/download_controller.dart';

class DownloadSheet extends ConsumerStatefulWidget {
  const DownloadSheet({super.key, required this.book});

  final Book book;

  @override
  ConsumerState<DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends ConsumerState<DownloadSheet> {
  bool _cancelling = false;

  void _cancel() {
    setState(() => _cancelling = true);
    ref.read(downloadControllerProvider.notifier).cancel(widget.book.id);
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(
      downloadControllerProvider.select(
        (active) => active?.bookId == widget.book.id ? active?.progress : null,
      ),
    );
    final fraction = progress?.fraction;
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                widget.book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge,
              ),
              const SizedBox(height: 20),
              LinearProgressIndicator(
                value: fraction,
                semanticsLabel: progress == null
                    ? AppStrings.preparingDownload
                    : fraction == null
                    ? AppStrings.downloadingUnknownSize
                    : AppStrings.percent(fraction),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    progress == null
                        ? AppStrings.preparingDownload
                        : fraction == null
                        ? AppStrings.downloadingUnknownSize
                        : AppStrings.downloading(fraction),
                    style: text.labelMedium,
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      AppStrings.downloadSize(
                        formatBytes(progress.receivedBytes),
                        progress.totalBytes == null
                            ? null
                            : formatBytes(progress.totalBytes!),
                      ),
                      style: text.bodySmall,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _cancelling ? null : _cancel,
                  child: Text(
                    _cancelling ? AppStrings.cancelling : AppStrings.cancel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
