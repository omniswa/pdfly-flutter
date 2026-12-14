import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/goal_evaluator.dart';
import '../providers/reading_stats_providers.dart';
import '../screens/reading_stats_screen.dart';
import '../stats_strings.dart';

class GoalCelebrationHost extends ConsumerStatefulWidget {
  const GoalCelebrationHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<GoalCelebrationHost> createState() =>
      _GoalCelebrationHostState();
}

class _GoalCelebrationHostState extends ConsumerState<GoalCelebrationHost> {
  late final AppLifecycleListener _lifecycle;
  Future<void> _checks = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(statsRevisionProvider.notifier).bump(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleCheck());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _scheduleCheck() {
    _checks = _checks.then((_) => _check());
  }

  Future<void> _check() async {
    if (!mounted) return;
    final tracker = ref.read(readingTrackerProvider);
    if (tracker.isReading) return;
    try {
      final repository = ref.read(statsRepositoryProvider);
      final now = DateTime.now();
      await evaluateGoals(repository, now);
      final pending = [
        for (final c in (await repository.load()).completions)
          if (!c.celebrated) c,
      ];
      if (pending.isEmpty || !mounted || tracker.isReading) return;
      for (final completion in pending) {
        await repository.markCelebrated(completion);
      }

      final current = pending.where((c) => c.isCurrent(now)).toList();
      if (current.isEmpty || !mounted) return;
      final message = current.length == 1
          ? StatsStrings.goalReached(
              StatsStrings.goalName(current.first.metric, current.first.period),
            )
          : StatsStrings.goalsReached(current.length);
      _show(message);
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }

  void _show(String message) {
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: false,
        content: Row(
          children: [
            const Icon(Icons.emoji_events_outlined, color: Colors.amber),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        action: SnackBarAction(
          label: StatsStrings.view,
          onPressed: () {
            if (navigator.mounted) ReadingStatsScreen.open(navigator);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(statsRevisionProvider, (_, _) => _scheduleCheck());
    return widget.child;
  }
}
