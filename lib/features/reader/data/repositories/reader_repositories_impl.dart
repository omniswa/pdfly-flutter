import 'package:sqflite/sqflite.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../data/local/db_guard.dart';
import '../../../../data/local/db_schema.dart';
import '../../domain/entities/reader_preferences.dart';
import '../../domain/entities/reading_state.dart';
import '../../domain/repositories/reader_repositories.dart';

class SqliteReadingStateRepository implements ReadingStateRepository {
  const SqliteReadingStateRepository(this._db);

  final Database _db;

  @override
  Future<ReadingState?> find(int bookId) => guardDb(() async {
    final rows = await _db.query(
      DbSchema.readingStates,
      where: '${DbSchema.bookId} = ?',
      whereArgs: [bookId],
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    double real(String column) => (row[column]! as num).toDouble();
    return ReadingState(
      bookId: bookId,
      position: ReadingPosition(
        page: row[DbSchema.page]! as int,
        anchorX: real(DbSchema.anchorX),
        anchorY: real(DbSchema.anchorY),
        zoom: real(DbSchema.zoom),
      ),
      totalPages: row[DbSchema.totalPages]! as int,
      progress: real(DbSchema.progress),
      lastReadAt: DateTime.fromMillisecondsSinceEpoch(
        row[DbSchema.lastReadAt]! as int,
      ),
    );
  });

  @override
  Future<void> save(ReadingState state) => guardDb(
    () => _db.insert(DbSchema.readingStates, {
      DbSchema.bookId: state.bookId,
      DbSchema.page: state.position.page,
      DbSchema.anchorX: state.position.anchorX,
      DbSchema.anchorY: state.position.anchorY,
      DbSchema.zoom: state.position.zoom,
      DbSchema.totalPages: state.totalPages,
      DbSchema.progress: state.progress,
      DbSchema.lastReadAt: state.lastReadAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );
}

class SqlitePreferencesRepository implements PreferencesRepository {
  const SqlitePreferencesRepository(this._db);

  static const String _theme = 'reading_theme';
  static const String _scrollMode = 'scroll_mode';
  static const String _spacing = 'page_spacing';

  final Database _db;

  @override
  Future<ReaderPreferences> load() => guardDb(() async {
    final rows = await _db.query(DbSchema.preferences);
    final values = {
      for (final row in rows)
        row[DbSchema.key]! as String: row[DbSchema.value]! as String,
    };
    const fallback = ReaderPreferences();
    return ReaderPreferences(
      theme: ReadingTheme.values.asNameMap()[values[_theme]] ?? fallback.theme,
      scrollMode:
          ScrollMode.values.asNameMap()[values[_scrollMode]] ??
          fallback.scrollMode,
      pageSpacing:
          (double.tryParse(values[_spacing] ?? '') ?? fallback.pageSpacing)
              .clamp(ReaderConfig.minPageSpacing, ReaderConfig.maxPageSpacing),
    );
  });

  @override
  Future<void> save(ReaderPreferences preferences) => guardDb(() async {
    final batch = _db.batch();
    final entries = {
      _theme: preferences.theme.name,
      _scrollMode: preferences.scrollMode.name,
      _spacing: '${preferences.pageSpacing}',
    };
    for (final MapEntry(:key, :value) in entries.entries) {
      batch.insert(DbSchema.preferences, {
        DbSchema.key: key,
        DbSchema.value: value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  });
}
