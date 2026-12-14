import 'dart:math' as math;

import 'calendar.dart';
import 'stats_models.dart';

abstract final class StatsCalculator {
  /// Reading this long, or reading one page, makes a day count.
  static const int _streakSeconds = 60;

  static StatsSummary summarize(
    StatsSnapshot snapshot,
    StatsRange range,
    DateTime now,
  ) {
    final from = range.startDay(now);
    final today = Calendar.dayOf(now);
    var seconds = 0;
    var pages = 0;
    for (final day in snapshot.activity) {
      if (day.day < from || day.day > today) continue;
      seconds += day.seconds;
      pages += day.pages;
    }
    final active = activeDays(snapshot);
    return StatsSummary(
      booksCompleted: _booksBetween(snapshot, from, today),
      pagesRead: pages,
      readingTime: Duration(seconds: seconds),
      currentStreak: currentStreak(active, today),
      bestStreak: longestStreak(active, from, today),
    );
  }

  /// Days that had reading, or on which a goal was reached.
  static Set<int> activeDays(StatsSnapshot snapshot) => {
    for (final day in snapshot.activity)
      if (day.pages > 0 || day.seconds >= _streakSeconds) day.day,
    for (final completion in snapshot.completions) completion.completedOn,
  };

  static int currentStreak(Set<int> active, int today) {
    // A day that is not over yet cannot break the streak.
    var day = active.contains(today) ? today : Calendar.shift(today, -1);
    var length = 0;
    while (active.contains(day)) {
      length++;
      day = Calendar.shift(day, -1);
    }
    return length;
  }

  static int longestStreak(Set<int> active, int from, int to) {
    var best = 0;
    var run = 0;
    for (var day = from; day <= to; day = Calendar.shift(day, 1)) {
      run = active.contains(day) ? run + 1 : 0;
      best = math.max(best, run);
    }
    return best;
  }

  static int current(StatsSnapshot snapshot, ReadingGoal goal, DateTime now) {
    final from = goal.period.startDay(now);
    final today = Calendar.dayOf(now);
    if (goal.metric == GoalMetric.books) {
      return _booksBetween(snapshot, from, today);
    }
    var total = 0;
    for (final day in snapshot.activity) {
      if (day.day < from || day.day > today) continue;
      total += goal.metric == GoalMetric.pages ? day.pages : day.seconds;
    }
    return goal.metric == GoalMetric.minutes ? total ~/ 60 : total;
  }

  static GoalProgress progress(
    StatsSnapshot snapshot,
    ReadingGoal goal,
    DateTime now,
  ) {
    final value = current(snapshot, goal, now);
    final flagged = snapshot.completions.any(
      (c) =>
          c.metric == goal.metric &&
          c.period == goal.period &&
          c.isCurrent(now),
    );
    return GoalProgress(
      goal: goal,
      current: value,
      completed: flagged || value >= goal.target,
    );
  }

  static int _booksBetween(StatsSnapshot snapshot, int from, int to) =>
      snapshot.books.where((book) {
        final day = Calendar.dayOf(book.completedAt);
        return day >= from && day <= to;
      }).length;
}
