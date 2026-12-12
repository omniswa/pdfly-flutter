import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_config.dart';
import '../../domain/entities/reading_state.dart';
import '../../domain/repositories/reader_repositories.dart';

/// Debounces position writes for one open book. It holds no widget or provider
/// references, so it can safely flush while the screen is being torn down.
class ReadingSession {
  ReadingSession(this._repository, {required this.onClosed});

  final ReadingStateRepository _repository;

  /// Called after the final write so the library can show fresh progress.
  final Future<void> Function() onClosed;

  Timer? _debounce;
  ReadingState? _pending;

  void record(ReadingState state) {
    _pending = state;
    _debounce?.cancel();
    _debounce = Timer(ReaderConfig.saveDebounce, () => unawaited(flush()));
  }

  Future<void> flush() async {
    _debounce?.cancel();
    final state = _pending;
    if (state == null) return;
    _pending = null;
    try {
      await _repository.save(state);
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stackTrace));
    }
  }

  Future<void> close() async {
    await flush();
    await onClosed();
  }
}
