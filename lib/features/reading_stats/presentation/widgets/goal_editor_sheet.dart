import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../domain/stats_models.dart';
import '../stats_strings.dart';

typedef GoalEdit = ({ReadingGoal goal, bool delete});

class GoalEditorSheet extends StatefulWidget {
  const GoalEditorSheet({super.key, this.goal, required this.existing});

  final ReadingGoal? goal;
  final List<ReadingGoal> existing;

  @override
  State<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<GoalEditorSheet> {
  static const int _maxTarget = 100000;

  late GoalMetric _metric = widget.goal?.metric ?? GoalMetric.pages;
  late GoalPeriod _period = widget.goal?.period ?? GoalPeriod.daily;
  late int _target = widget.goal?.target ?? 20;
  int _step = 1;
  bool _showTargetError = false;

  ReadingGoal? get _saved => widget.existing
      .where((g) => g.metric == _metric && g.period == _period)
      .firstOrNull;

  void _adjustTarget(int amount) {
    setState(() {
      _target = (_target + amount).clamp(1, _maxTarget).toInt();
      _showTargetError = false;
    });
  }

  void _submit() {
    if (_target < 1 || _target > _maxTarget) {
      setState(() => _showTargetError = true);
      return;
    }
    Navigator.pop<GoalEdit>(context, (
      goal: ReadingGoal(metric: _metric, period: _period, target: _target),
      delete: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.goal;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SizedBox.square(
                      dimension: 52,
                      child: Icon(
                        Icons.track_changes_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing == null
                              ? StatsStrings.newGoal
                              : StatsStrings.editGoal,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Read more, one goal at a time.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (editing == null) ...[
                Text('What to track', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final metric in GoalMetric.values)
                      ChoiceChip(
                        label: Text(StatsStrings.metric(metric)),
                        selected: _metric == metric,
                        onSelected: (_) => setState(() => _metric = metric),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Goal frequency', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final period in GoalPeriod.values)
                      ChoiceChip(
                        label: Text(StatsStrings.period(period)),
                        selected: _period == period,
                        onSelected: (_) => setState(() => _period = period),
                      ),
                  ],
                ),
              ] else
                Text(
                  StatsStrings.goalName(_metric, _period),
                  style: theme.textTheme.titleMedium,
                ),
              const SizedBox(height: 24),
              Text(StatsStrings.target, style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              InputDecorator(
                decoration: InputDecoration(
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  errorText: _showTargetError
                      ? StatsStrings.invalidTarget
                      : null,
                  helperText: editing == null && _saved != null
                      ? StatsStrings.replacesTarget(_saved!.target)
                      : null,
                ),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Decrease by $_step',
                      onPressed: _target <= 1
                          ? null
                          : () => _adjustTarget(-_step),
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$_target',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            StatsStrings.metric(_metric).toLowerCase(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Increase by $_step',
                      onPressed: _target >= _maxTarget
                          ? null
                          : () => _adjustTarget(_step),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Step size', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('1')),
                  ButtonSegment(value: 10, label: Text('10')),
                  ButtonSegment(value: 100, label: Text('100')),
                  ButtonSegment(value: 1000, label: Text('1,000')),
                ],
                selected: {_step},
                onSelectionChanged: (selection) =>
                    setState(() => _step = selection.first),
                showSelectedIcon: false,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  if (editing != null)
                    IconButton(
                      tooltip: StatsStrings.deleteGoal,
                      onPressed: () => Navigator.pop<GoalEdit>(context, (
                        goal: editing,
                        delete: true,
                      )),
                      icon: const Icon(Icons.delete_outline),
                      style: IconButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                    ),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(AppStrings.cancel),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text(AppStrings.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
