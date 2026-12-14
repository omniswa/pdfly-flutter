import 'stats_models.dart';

abstract interface class StatsRepository {
  Future<StatsSnapshot> load();

  Future<void> addReadingTime(int day, String bookKey, int seconds);

  /// A page counts once per book per day.
  Future<void> addPage(int day, String bookKey, int page);

  /// Ignored if the book was recorded before, including if later removed.
  Future<void> addCompletedBook(String bookKey, String title, DateTime at);

  Future<void> removeCompletedBook(int id);

  /// Creates the goal, or changes the target of the existing one.
  Future<void> saveGoal(ReadingGoal goal);

  Future<void> deleteGoal(GoalMetric metric, GoalPeriod period);

  /// Ignored if this goal already has a flag for this period.
  Future<void> addGoalCompletion(GoalCompletion completion);

  Future<void> markCelebrated(GoalCompletion completion);
}
