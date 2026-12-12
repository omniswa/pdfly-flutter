import '../entities/reader_preferences.dart';
import '../entities/reading_state.dart';

abstract interface class ReadingStateRepository {
  Future<ReadingState?> find(int bookId);

  Future<void> save(ReadingState state);
}

abstract interface class PreferencesRepository {
  Future<ReaderPreferences> load();

  Future<void> save(ReaderPreferences preferences);
}
