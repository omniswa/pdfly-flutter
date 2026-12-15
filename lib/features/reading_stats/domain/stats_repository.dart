import 'stats_models.dart';

abstract interface class StatsRepository {
  Future<StatsSnapshot> load();

  Future<void> addReadingTime(int day, String bookKey, int seconds);

  Future<void> addPage(int day, String bookKey, int page);

  Future<void> addCompletedBook(String bookKey, String title, DateTime at);

  Future<void> removeCompletedBook(int id);

  Future<void> saveGoal(ReadingGoal goal);

  Future<void> deleteGoal(GoalMetric metric, GoalPeriod period);

  Future<void> addGoalCompletion(GoalCompletion completion);

  Future<void> markCelebrated(GoalCompletion completion);
}
