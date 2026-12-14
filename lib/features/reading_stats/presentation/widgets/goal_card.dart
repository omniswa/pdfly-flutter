import 'package:material_ui/material_ui.dart';

import '../../domain/stats_models.dart';
import '../stats_strings.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.progress, required this.onEdit});

  static const Duration _animation = Duration(milliseconds: 600);

  final GoalProgress progress;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final goal = progress.goal;
    final done = progress.completed;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _animation;

    return Card(
      color: done ? scheme.primaryContainer : null,
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        onTap: onEdit,
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        textColor: done ? scheme.onPrimaryContainer : null,
        iconColor: done ? scheme.onPrimaryContainer : null,
        leading: SizedBox.square(
          dimension: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress.fraction),
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => CircularProgressIndicator(
                    value: value,
                    strokeWidth: 4,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
              ),
              if (done) const Icon(Icons.check, size: 22),
            ],
          ),
        ),
        title: Text(StatsStrings.goalName(goal.metric, goal.period)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              StatsStrings.goalCount(
                progress.current,
                goal.target,
                goal.metric,
              ),
            ),
            if (done)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.emoji_events,
                    size: 16,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 4),
                  const Text(StatsStrings.completed),
                ],
              ),
          ],
        ),
        trailing: const Icon(Icons.edit_outlined),
      ),
    );
  }
}
