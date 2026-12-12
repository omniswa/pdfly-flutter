import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/reader_preferences.dart';

final preferencesControllerProvider =
    AsyncNotifierProvider<PreferencesController, ReaderPreferences>(PreferencesController.new);

class PreferencesController extends AsyncNotifier<ReaderPreferences> {
  @override
  Future<ReaderPreferences> build() async {
    try {
      return await ref.watch(preferencesRepositoryProvider).load();
    } on Exception catch (error, stackTrace) {
      // Preferences are not worth blocking the reader for.
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stackTrace));
      return const ReaderPreferences();
    }
  }

  ReaderPreferences get _current => state.value ?? const ReaderPreferences();

  Future<void> toggleTheme() => _update(
        _current.copyWith(
          theme: _current.theme == ReadingTheme.night ? ReadingTheme.original : ReadingTheme.night,
        ),
      );

  Future<void> toggleScrollMode() => _update(
        _current.copyWith(
          scrollMode: _current.scrollMode == ScrollMode.continuous
              ? ScrollMode.paged
              : ScrollMode.continuous,
        ),
      );

  /// [persist] is false while the slider is still being dragged.
  Future<void> setSpacing(double spacing, {required bool persist}) =>
      _update(_current.copyWith(pageSpacing: spacing), persist: persist);

  Future<void> _update(ReaderPreferences next, {bool persist = true}) async {
    state = AsyncData(next);
    if (!persist) return;
    try {
      await ref.read(preferencesRepositoryProvider).save(next);
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stackTrace));
    }
  }
}
