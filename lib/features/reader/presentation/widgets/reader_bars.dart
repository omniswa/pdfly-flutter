import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/reader_preferences.dart';

@immutable
class PageStatus {
  const PageStatus({
    required this.page,
    required this.totalPages,
    required this.progress,
  });

  final int page;
  final int totalPages;
  final double progress;

  @override
  bool operator ==(Object other) =>
      other is PageStatus &&
      other.page == page &&
      other.totalPages == totalPages &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(page, totalPages, progress);
}

class AutoHideBar extends StatelessWidget {
  const AutoHideBar({
    super.key,
    required this.visible,
    required this.alignment,
    required this.child,
  });

  final bool visible;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : Offset(0, alignment.y),
          duration: ReaderConfig.toolbarAnimation,
          curve: Curves.easeOutCubic,
          child: Material(elevation: 2, child: child),
        ),
      ),
    ),
  );
}

class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({super.key, required this.title, this.onContents});

  final String title;

  final VoidCallback? onContents;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SizedBox(
      height: kToolbarHeight,
      child: Row(
        children: [
          IconButton(
            tooltip: AppStrings.back,
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (onContents != null)
            IconButton(
              tooltip: AppStrings.contents,
              icon: const Icon(Icons.toc),
              onPressed: onContents,
            ),
        ],
      ),
    ),
  );
}

class ReaderBottomBar extends StatefulWidget {
  const ReaderBottomBar({
    super.key,
    required this.status,
    required this.preferences,
    required this.onJump,
    required this.onToggleTheme,
    required this.onToggleScrollMode,
    required this.onSpacingChanged,
    required this.onSpacingChangeEnd,
  });

  final ValueListenable<PageStatus?> status;
  final ReaderPreferences preferences;
  final ValueChanged<int> onJump;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleScrollMode;
  final ValueChanged<double> onSpacingChanged;
  final ValueChanged<double> onSpacingChangeEnd;

  @override
  State<ReaderBottomBar> createState() => _ReaderBottomBarState();
}

class _ReaderBottomBarState extends State<ReaderBottomBar> {
  double? _scrub;

  @override
  Widget build(BuildContext context) {
    final night = widget.preferences.theme == ReadingTheme.night;
    final continuous = widget.preferences.scrollMode == ScrollMode.continuous;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<PageStatus?>(
              valueListenable: widget.status,
              builder: (context, status, _) {
                if (status == null) return const SizedBox(height: 48);
                final page = _scrub?.round() ?? status.page;
                return Row(
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 64),
                      child: Text(AppStrings.pageOf(page, status.totalPages)),
                    ),
                    Expanded(
                      child: Slider(
                        min: 1,
                        max: status.totalPages > 1
                            ? status.totalPages.toDouble()
                            : 2,
                        value: page.clamp(1, status.totalPages).toDouble(),
                        onChanged: status.totalPages > 1
                            ? (value) => setState(() => _scrub = value)
                            : null,
                        onChangeEnd: (value) {
                          setState(() => _scrub = null);
                          widget.onJump(value.round());
                        },
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 40),
                      child: Text(
                        AppStrings.percent(status.progress),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                );
              },
            ),
            Row(
              children: [
                IconButton(
                  tooltip: night
                      ? AppStrings.originalMode
                      : AppStrings.nightMode,
                  icon: Icon(
                    night
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  onPressed: widget.onToggleTheme,
                ),
                IconButton(
                  tooltip: continuous
                      ? AppStrings.pagedMode
                      : AppStrings.continuousMode,
                  icon: Icon(
                    continuous
                        ? Icons.swipe_outlined
                        : Icons.swipe_vertical_outlined,
                  ),
                  onPressed: widget.onToggleScrollMode,
                ),
                if (continuous) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: AppStrings.pageSpacing,
                    child: Icon(
                      Icons.format_line_spacing_outlined,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      min: ReaderConfig.minPageSpacing,
                      max: ReaderConfig.maxPageSpacing,
                      divisions: ReaderConfig.spacingDivisions,
                      label: '${widget.preferences.pageSpacing.round()}',
                      value: widget.preferences.pageSpacing,
                      onChanged: widget.onSpacingChanged,
                      onChangeEnd: widget.onSpacingChangeEnd,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
