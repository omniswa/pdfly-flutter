import 'calendar.dart';
import 'stats_calculator.dart';
import 'stats_models.dart';
import 'stats_repository.dart';

/// Writes the completion flag for every goal reached in its current period.
Future<void> evaluateGoals(StatsRepository repository, DateTime now) async {
  final snapshot = await repository.load();
  for (final goal in snapshot.goals) {
    if (StatsCalculator.current(snapshot, goal, now) < goal.target) continue;
    await repository.addGoalCompletion(
      GoalCompletion(
        metric: goal.metric,
        period: goal.period,
        periodStart: goal.period.startDay(now),
        completedOn: Calendar.dayOf(now),
        target: goal.target,
      ),
    );
  }
}
