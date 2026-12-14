import 'calendar.dart';

enum StatsRange {
  week,
  month,
  year;

  /// First day of the current calendar week, month or year.
  int startDay(DateTime now) => switch (this) {
    week => Calendar.startOfWeek(now),
    month => Calendar.startOfMonth(now),
    year => Calendar.startOfYear(now),
  };
}

enum GoalMetric { pages, minutes, books }

enum GoalPeriod {
  daily,
  weekly,
  monthly;

  int startDay(DateTime now) => switch (this) {
    daily => Calendar.dayOf(now),
    weekly => Calendar.startOfWeek(now),
    monthly => Calendar.startOfMonth(now),
  };
}

/// There is at most one goal per metric and period.
class ReadingGoal {
  const ReadingGoal({
    required this.metric,
    required this.period,
    required this.target,
  }) : assert(target > 0);

  final GoalMetric metric;
  final GoalPeriod period;
  final int target;
}

/// Written once when a goal is first reached in a period.
class GoalCompletion {
  const GoalCompletion({
    required this.metric,
    required this.period,
    required this.periodStart,
    required this.completedOn,
    required this.target,
    this.celebrated = false,
  });

  final GoalMetric metric;
  final GoalPeriod period;
  final int periodStart;
  final int completedOn;
  final int target;
  final bool celebrated;

  bool isCurrent(DateTime now) => periodStart == period.startDay(now);
}

class DailyActivity {
  const DailyActivity({required this.day, this.seconds = 0, this.pages = 0});

  final int day;
  final int seconds;
  final int pages;
}

class CompletedBook {
  const CompletedBook({
    required this.id,
    required this.title,
    required this.completedAt,
  });

  final int id;
  final String title;
  final DateTime completedAt;
}

class StatsSnapshot {
  const StatsSnapshot({
    this.activity = const [],
    this.books = const [],
    this.goals = const [],
    this.completions = const [],
  });

  final List<DailyActivity> activity;

  /// Newest first.
  final List<CompletedBook> books;
  final List<ReadingGoal> goals;
  final List<GoalCompletion> completions;

  bool get hasHistory => activity.isNotEmpty || books.isNotEmpty;
}

class StatsSummary {
  const StatsSummary({
    required this.booksCompleted,
    required this.pagesRead,
    required this.readingTime,
    required this.currentStreak,
    required this.bestStreak,
  });

  final int booksCompleted;
  final int pagesRead;
  final Duration readingTime;

  /// Consecutive days up to today (or yesterday, if today is still open).
  final int currentStreak;

  /// Longest run of days inside the selected range.
  final int bestStreak;
}

class GoalProgress {
  const GoalProgress({
    required this.goal,
    required this.current,
    required this.completed,
  });

  final ReadingGoal goal;

  /// Not capped at the target.
  final int current;

  /// Stays true for the rest of the period, even if the target is raised.
  final bool completed;

  double get fraction =>
      completed ? 1 : (current / goal.target).clamp(0.0, 1.0);
}
