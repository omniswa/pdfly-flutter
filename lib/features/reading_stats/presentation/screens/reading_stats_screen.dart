import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../catalog/presentation/widgets/message_view.dart';
import '../../domain/stats_calculator.dart';
import '../../domain/stats_models.dart';
import '../providers/reading_stats_providers.dart';
import '../stats_strings.dart';
import '../widgets/goal_card.dart';
import '../widgets/goal_editor_sheet.dart';
import '../widgets/stat_grid.dart';

class ReadingStatsScreen extends ConsumerWidget {
  const ReadingStatsScreen({super.key});

  static const String _routeName = '/reading-stats';

  static void open(NavigatorState navigator) {
    var showing = false;
    navigator.popUntil((route) {
      showing = route.settings.name == _routeName;
      return true;
    });
    if (showing) return;
    navigator.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: _routeName),
        builder: (_) => const ReadingStatsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(readingStatsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(StatsStrings.title)),
      body: SafeArea(
        bottom: false,
        child: stats.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => MessageView(
            icon: Icons.error_outline,
            message: describeError(error),
            actionLabel: AppStrings.retry,
            onAction: () => ref.invalidate(readingStatsProvider),
          ),
          data: (snapshot) => _StatsBody(snapshot),
        ),
      ),
    );
  }
}

class _FinishedBookCard extends StatelessWidget {
  const _FinishedBookCard({
    super.key,
    required this.book,
    required this.onRemove,
  });

  final CompletedBook book;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 84,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 8,
                    top: 0,
                    bottom: 0,
                    child: VerticalDivider(
                      width: 2,
                      thickness: 2,
                      color: colors.onPrimaryContainer.withValues(alpha: 0.16),
                    ),
                  ),
                  Icon(
                    Icons.menu_book_rounded,
                    size: 34,
                    color: colors.onPrimaryContainer,
                  ),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: colors.tertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        StatsStrings.completed,
                        style: text.labelMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatDate(book.completedAt),
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: StatsStrings.removeFromHistory,
              onPressed: onRemove,
              icon: Icon(Icons.close_rounded, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsBody extends ConsumerWidget {
  const _StatsBody(this.snapshot);

  final StatsSnapshot snapshot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(statsRangeProvider);
    final now = DateTime.now();
    final summary = StatsCalculator.summarize(snapshot, range, now);
    final text = Theme.of(context).textTheme;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          sliver: SliverList.list(
            children: [
              SegmentedButton<StatsRange>(
                segments: [
                  for (final option in StatsRange.values)
                    ButtonSegment(
                      value: option,
                      label: Text(StatsStrings.range(option)),
                    ),
                ],
                selected: {range},
                onSelectionChanged: (selection) => ref
                    .read(statsRangeProvider.notifier)
                    .select(selection.single),
              ),
              const SizedBox(height: 16),
              StatGrid(summary: summary, range: range),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(StatsStrings.goals, style: text.titleMedium),
                  ),
                  TextButton.icon(
                    onPressed: () => _editGoal(context, ref, null),
                    icon: const Icon(Icons.add),
                    label: const Text(StatsStrings.addGoal),
                  ),
                ],
              ),
              if (snapshot.goals.isEmpty)
                Text(StatsStrings.noGoals, style: text.bodyMedium),
              for (final goal in snapshot.goals)
                GoalCard(
                  key: ValueKey((goal.metric, goal.period)),
                  progress: StatsCalculator.progress(snapshot, goal, now),
                  onEdit: () => _editGoal(context, ref, goal),
                ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(StatsStrings.history, style: text.titleMedium),
                  ),
                  if (snapshot.books.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${snapshot.books.length}',
                        style: text.labelMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (snapshot.books.isEmpty)
                Text(StatsStrings.noHistory, style: text.bodyMedium),
            ],
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.builder(
            itemCount: snapshot.books.length,
            itemBuilder: (context, index) {
              final book = snapshot.books[index];
              return _FinishedBookCard(
                key: ValueKey(book.id),
                book: book,
                onRemove: () => _removeBook(context, ref, book),
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    ReadingGoal? goal,
  ) async {
    final result = await showModalBottomSheet<GoalEdit>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => GoalEditorSheet(goal: goal, existing: snapshot.goals),
    );
    if (result == null || !context.mounted) return;
    final controller = ref.read(readingStatsProvider.notifier);
    await _guard(
      context,
      () => result.delete
          ? controller.deleteGoal(result.goal)
          : controller.saveGoal(result.goal),
    );
  }

  Future<void> _removeBook(
    BuildContext context,
    WidgetRef ref,
    CompletedBook book,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text(StatsStrings.removeFromHistory),
        content: const Text(StatsStrings.removeBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text(AppStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text(AppStrings.remove),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final controller = ref.read(readingStatsProvider.notifier);
    await _guard(context, () => controller.removeBook(book.id));
  }

  Future<void> _guard(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } on Exception catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }
}
