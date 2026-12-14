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
              if (!snapshot.hasHistory) ...[
                Text(StatsStrings.noActivity, style: text.bodyMedium),
                const SizedBox(height: 12),
              ],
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
              Text(StatsStrings.history, style: text.titleMedium),
              const SizedBox(height: 8),
              if (snapshot.books.isEmpty)
                Text(StatsStrings.noHistory, style: text.bodyMedium),
            ],
          ),
        ),
        SliverList.builder(
          itemCount: snapshot.books.length,
          itemBuilder: (context, index) {
            final book = snapshot.books[index];
            return ListTile(
              key: ValueKey(book.id),
              contentPadding: const EdgeInsets.only(left: 20, right: 8),
              leading: const Icon(Icons.task_alt),
              title: Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(formatDate(book.completedAt)),
              trailing: IconButton(
                tooltip: StatsStrings.removeFromHistory,
                icon: const Icon(Icons.close),
                onPressed: () => _removeBook(context, ref, book),
              ),
            );
          },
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
