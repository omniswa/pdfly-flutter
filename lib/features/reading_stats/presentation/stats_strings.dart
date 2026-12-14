import '../domain/stats_models.dart';

abstract final class StatsStrings {
  static const String title = 'Reading Stats';
  static const String booksCompleted = 'Books completed';
  static const String pagesRead = 'Pages read';
  static const String readingTime = 'Reading time';
  static const String streak = 'Streak';
  static const String goals = 'Reading goals';
  static const String addGoal = 'Add goal';
  static const String newGoal = 'New goal';
  static const String editGoal = 'Edit goal';
  static const String deleteGoal = 'Delete goal';
  static const String target = 'Target';
  static const String invalidTarget = 'Enter a number from 1 to 100000';
  static const String noGoals = 'Set a daily, weekly or monthly goal.';
  static const String completed = 'Completed';
  static const String history = 'Completed books';
  static const String noHistory = 'Books you finish will appear here.';
  static const String noActivity =
      'Stats are counted from now on. Open a book to start.';
  static const String removeFromHistory = 'Remove from history';
  static const String removeBody =
      'It no longer counts in your stats. The book itself is not touched.';
  static const String view = 'View';

  static String replacesTarget(int target) =>
      'Replaces your current target of $target';

  static String range(StatsRange range) => switch (range) {
    StatsRange.week => 'Week',
    StatsRange.month => 'Month',
    StatsRange.year => 'Year',
  };

  static String metric(GoalMetric metric) => switch (metric) {
    GoalMetric.pages => 'Pages',
    GoalMetric.minutes => 'Minutes',
    GoalMetric.books => 'Books',
  };

  static String period(GoalPeriod period) => switch (period) {
    GoalPeriod.daily => 'Daily',
    GoalPeriod.weekly => 'Weekly',
    GoalPeriod.monthly => 'Monthly',
  };

  static String goalName(GoalMetric m, GoalPeriod p) =>
      '${period(p)} ${metric(m).toLowerCase()}';

  static String goalCount(int current, int target, GoalMetric m) =>
      '$current / $target ${metric(m).toLowerCase()}';

  static String days(int count) => '$count ${count == 1 ? 'day' : 'days'}';

  static String bestStreak(int count, StatsRange r) =>
      'Best: ${days(count)}'; // this ${range(r).toLowerCase()} (add if needed)

  static String goalReached(String name) => 'Goal reached: $name';

  static String goalsReached(int count) => '$count reading goals reached';

  static String duration(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes % 60;
    return hours == 0 ? '${minutes}m' : '${hours}h ${minutes}m';
  }
}
