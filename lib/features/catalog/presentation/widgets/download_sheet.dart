import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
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
    final fraction = ref.watch(
      downloadControllerProvider.select(
        (active) => active?.bookId == widget.book.id ? active?.fraction : null,
      ),
    );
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
                semanticsLabel: fraction == null
                    ? AppStrings.preparingDownload
                    : AppStrings.percent(fraction),
              ),
              const SizedBox(height: 8),
              Text(
                fraction == null
                    ? AppStrings.preparingDownload
                    : AppStrings.downloading(fraction),
                style: text.labelMedium,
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
