import 'package:material_ui/material_ui.dart';

import '../../domain/stats_models.dart';
import '../stats_strings.dart';

class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.summary, required this.range});

  final StatsSummary summary;
  final StatsRange range;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _row(
        _StatCard(
          icon: Icons.task_alt,
          label: StatsStrings.booksCompleted,
          value: '${summary.booksCompleted}',
        ),
        _StatCard(
          icon: Icons.description_outlined,
          label: StatsStrings.pagesRead,
          value: '${summary.pagesRead}',
        ),
      ),
      const SizedBox(height: 12),
      _row(
        _StatCard(
          icon: Icons.schedule,
          label: StatsStrings.readingTime,
          value: StatsStrings.duration(summary.readingTime),
        ),
        _StatCard(
          icon: Icons.local_fire_department_outlined,
          label: StatsStrings.streak,
          value: StatsStrings.days(summary.currentStreak),
          detail: StatsStrings.bestStreak(summary.bestStreak, range),
        ),
      ),
    ],
  );

  Widget _row(Widget left, Widget right) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text(value, style: theme.textTheme.headlineMedium),
              Text(label, style: theme.textTheme.titleSmall),
              if (detail case final detail?)
                Text(detail, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
