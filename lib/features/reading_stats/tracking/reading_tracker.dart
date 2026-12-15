import 'dart:async';

import '../../reader/domain/services/reading_activity_listener.dart';
import '../domain/calendar.dart';
import '../domain/goal_evaluator.dart';
import '../domain/stats_repository.dart';

class ReadingTracker implements ReadingActivityListener {
  ReadingTracker(
    this._repository, {
    required this.onChanged,
    required this.onError,
    this.clock = DateTime.now,
  });

  static const Duration idleLimit = Duration(minutes: 10);

  static const Duration dwell = Duration(seconds: 3);

  static const Duration _tickInterval = Duration(seconds: 5);
  static const Duration _saveInterval = Duration(seconds: 30);

  final StatsRepository _repository;
  final void Function() onChanged;
  final void Function(Object error, StackTrace stackTrace) onError;
  final DateTime Function() clock;

  Future<void> _writes = Future<void>.value();
  int _openSessions = 0;

  bool get isReading => _openSessions > 0;

  Future<void> get settled => _writes;

  @override
  TrackedSession open({
    required String bookKey,
    required String title,
    required double initialProgress,
  }) {
    _openSessions++;
    return TrackedSession._(
      this,
      bookKey: bookKey,
      title: title,
      alreadyFinished: initialProgress >= 1,
    );
  }

  int _queued = 0;

  void _enqueue(Future<void> Function() write) {
    _queued++;
    _writes = _writes.then((_) async {
      try {
        await write();
      } on Exception catch (error, stackTrace) {
        onError(error, stackTrace);
      } finally {
        _queued--;
      }
      if (_queued > 0) return;
      try {
        await evaluateGoals(_repository, clock());
        onChanged();
      } on Exception catch (error, stackTrace) {
        onError(error, stackTrace);
      }
    });
  }
}

class TrackedSession implements ReadingActivitySession {
  TrackedSession._(
    this._tracker, {
    required this.bookKey,
    required this.title,
    required bool alreadyFinished,
  }) : _bookFinished = alreadyFinished {
    _lastTick = _lastInteraction = _tracker.clock();
    _start();
  }

  final ReadingTracker _tracker;
  final String bookKey;
  final String title;

  late DateTime _lastTick;
  late DateTime _lastInteraction;
  Timer? _timer;
  bool _paused = false;
  bool _closed = false;

  int? _page;
  Duration _onPage = Duration.zero;
  bool _pageCounted = false;

  bool _atEnd = false;
  Duration _onEnd = Duration.zero;
  bool _bookFinished;

  Duration _unsaved = Duration.zero;

  @override
  void pageShown({required int page, required double progress}) {
    if (_closed || _paused) return;
    tick();
    _lastInteraction = _lastTick;
    if (page != _page) {
      _page = page;
      _onPage = Duration.zero;
      _pageCounted = false;
    }
    final atEnd = progress >= 1;
    if (!atEnd) _onEnd = Duration.zero;
    _atEnd = atEnd;
  }

  @override
  void interaction() {
    if (_closed || _paused) return;
    tick();
    _lastInteraction = _lastTick;
  }

  @override
  void pause() {
    if (_closed || _paused) return;
    tick();
    _paused = true;
    _timer?.cancel();
    _saveTime();
  }

  @override
  void resume() {
    if (_closed || !_paused) return;
    _paused = false;
    _lastTick = _lastInteraction = _tracker.clock();
    _start();
  }

  @override
  void close() {
    if (_closed) return;
    tick();
    _closed = true;
    _timer?.cancel();
    _tracker._openSessions--;
    _saveTime();
    _tracker._enqueue(() async {});
  }

  void tick() {
    if (_closed || _paused) return;
    final now = _tracker.clock();
    final idleAt = _lastInteraction.add(ReadingTracker.idleLimit);
    final until = now.isBefore(idleAt) ? now : idleAt;
    final elapsed = until.difference(_lastTick);
    final day = Calendar.dayOf(_lastTick);
    _lastTick = now;
    if (elapsed <= Duration.zero) return;

    _unsaved += elapsed;
    if (_unsaved >= ReadingTracker._saveInterval ||
        day != Calendar.dayOf(now)) {
      _saveTime(day);
    }

    final page = _page;
    if (page != null && !_pageCounted) {
      _onPage += elapsed;
      if (_onPage >= ReadingTracker.dwell) {
        _pageCounted = true;
        _tracker._enqueue(
          () => _tracker._repository.addPage(day, bookKey, page),
        );
      }
    }

    if (_atEnd && !_bookFinished) {
      _onEnd += elapsed;
      if (_onEnd >= ReadingTracker.dwell) {
        _bookFinished = true;
        _tracker._enqueue(
          () => _tracker._repository.addCompletedBook(bookKey, title, now),
        );
      }
    }
  }

  void _start() {
    _timer = Timer.periodic(ReadingTracker._tickInterval, (_) => tick());
  }

  void _saveTime([int? day]) {
    final seconds = _unsaved.inSeconds;
    if (seconds <= 0) return;
    _unsaved -= Duration(seconds: seconds);
    final target = day ?? Calendar.dayOf(_lastTick);
    _tracker._enqueue(
      () => _tracker._repository.addReadingTime(target, bookKey, seconds),
    );
  }
}
