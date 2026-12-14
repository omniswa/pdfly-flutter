import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../../reader/presentation/providers/reading_activity_provider.dart';
import '../../data/sqlite_stats_repository.dart';
import '../../domain/calendar.dart';
import '../../domain/goal_evaluator.dart';
import '../../domain/stats_models.dart';
import '../../domain/stats_repository.dart';
import '../../tracking/reading_tracker.dart';

final List<Override> readingStatsOverrides = [
  readingActivityListenerProvider.overrideWith(
    (ref) => ref.watch(readingTrackerProvider),
  ),
];

final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => SqliteStatsRepository(),
);

final statsRevisionProvider = NotifierProvider<StatsRevision, int>(
  StatsRevision.new,
);

class StatsRevision extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final readingTrackerProvider = Provider<ReadingTracker>(
  (ref) => ReadingTracker(
    ref.watch(statsRepositoryProvider),
    onChanged: () {
      if (ref.mounted) ref.read(statsRevisionProvider.notifier).bump();
    },
    onError: (error, stackTrace) => FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stackTrace),
    ),
  ),
);

final statsRangeProvider = NotifierProvider<StatsRangeController, StatsRange>(
  StatsRangeController.new,
);

class StatsRangeController extends Notifier<StatsRange> {
  @override
  StatsRange build() => StatsRange.week;

  void select(StatsRange range) => state = range;
}

final readingStatsProvider =
    AsyncNotifierProvider.autoDispose<ReadingStatsController, StatsSnapshot>(
      ReadingStatsController.new,
    );

class ReadingStatsController extends AsyncNotifier<StatsSnapshot> {
  @override
  Future<StatsSnapshot> build() {
    ref.watch(statsRevisionProvider);
    final now = DateTime.now();
    final rollover = Timer(
      Calendar.nextMidnight(now).difference(now) + const Duration(seconds: 1),
      ref.invalidateSelf,
    );
    ref.onDispose(rollover.cancel);
    return ref.watch(statsRepositoryProvider).load();
  }

  Future<void> saveGoal(ReadingGoal goal) =>
      _change((repository) => repository.saveGoal(goal));

  Future<void> deleteGoal(ReadingGoal goal) =>
      _change((repository) => repository.deleteGoal(goal.metric, goal.period));

  Future<void> removeBook(int id) =>
      _change((repository) => repository.removeCompletedBook(id));

  Future<void> _change(
    Future<void> Function(StatsRepository repository) action,
  ) async {
    final repository = ref.read(statsRepositoryProvider);
    final revision = ref.read(statsRevisionProvider.notifier);
    await action(repository);
    await evaluateGoals(repository, DateTime.now());
    revision.bump();
  }
}
