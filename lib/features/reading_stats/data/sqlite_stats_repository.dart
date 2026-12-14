import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../data/local/db_guard.dart';
import '../domain/stats_models.dart';
import '../domain/stats_repository.dart';

/// Stats live in their own database file, so the app's schemas are untouched
/// and removing the feature leaves nothing to migrate.
class SqliteStatsRepository implements StatsRepository {
  SqliteStatsRepository();

  static const String _fileName = 'reading_stats.db';

  static const List<String> _createStatements = [
    '''
    CREATE TABLE activity (
      day INTEGER NOT NULL,
      book_key TEXT NOT NULL,
      seconds INTEGER NOT NULL,
      PRIMARY KEY (day, book_key)
    )''',
    '''
    CREATE TABLE pages (
      day INTEGER NOT NULL,
      book_key TEXT NOT NULL,
      page INTEGER NOT NULL,
      PRIMARY KEY (day, book_key, page)
    )''',
    '''
    CREATE TABLE completed_books (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      book_key TEXT NOT NULL UNIQUE,
      title TEXT NOT NULL,
      completed_at INTEGER NOT NULL,
      removed INTEGER NOT NULL DEFAULT 0
    )''',
    '''
    CREATE TABLE goals (
      metric TEXT NOT NULL,
      period TEXT NOT NULL,
      target INTEGER NOT NULL,
      PRIMARY KEY (metric, period)
    )''',
    '''
    CREATE TABLE goal_completions (
      metric TEXT NOT NULL,
      period TEXT NOT NULL,
      period_start INTEGER NOT NULL,
      completed_on INTEGER NOT NULL,
      target INTEGER NOT NULL,
      celebrated INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (metric, period, period_start)
    )''',
  ];

  static const String _dailyTotals = '''
    SELECT day, SUM(seconds) AS seconds, SUM(pages) AS pages FROM (
      SELECT day, seconds, 0 AS pages FROM activity
      UNION ALL
      SELECT day, 0 AS seconds, 1 AS pages FROM pages
    ) GROUP BY day ORDER BY day
  ''';

  Future<Database>? _opening;

  Future<Database> _open() => _opening ??= _openDatabase();

  Future<Database> _openDatabase() async {
    try {
      return await openDatabase(
        p.join(await getDatabasesPath(), _fileName),
        version: 1,
        onCreate: (db, _) async {
          final batch = db.batch();
          for (final statement in _createStatements) {
            batch.execute(statement);
          }
          await batch.commit(noResult: true);
        },
      );
    } on Object {
      _opening = null; // Let the next call try again.
      rethrow;
    }
  }

  Future<T> _run<T>(Future<T> Function(Database db) action) =>
      guardDb(() async => action(await _open()));

  @override
  Future<StatsSnapshot> load() => _run((db) async {
    final activity = await db.rawQuery(_dailyTotals);
    final books = await db.query(
      'completed_books',
      where: 'removed = 0',
      orderBy: 'completed_at DESC, id DESC',
    );
    final goals = await db.query('goals', orderBy: 'period, metric');
    final completions = await db.query('goal_completions');
    final metrics = GoalMetric.values.asNameMap();
    final periods = GoalPeriod.values.asNameMap();
    return StatsSnapshot(
      activity: [
        for (final row in activity)
          DailyActivity(
            day: row['day']! as int,
            seconds: row['seconds']! as int,
            pages: row['pages']! as int,
          ),
      ],
      books: [
        for (final row in books)
          CompletedBook(
            id: row['id']! as int,
            title: row['title']! as String,
            completedAt: DateTime.fromMillisecondsSinceEpoch(
              row['completed_at']! as int,
            ),
          ),
      ],
      goals: [
        for (final row in goals)
          if ((metrics[row['metric']], periods[row['period']]) case (
            final metric?,
            final period?,
          ))
            ReadingGoal(
              metric: metric,
              period: period,
              target: row['target']! as int,
            ),
      ],
      completions: [
        for (final row in completions)
          if ((metrics[row['metric']], periods[row['period']]) case (
            final metric?,
            final period?,
          ))
            GoalCompletion(
              metric: metric,
              period: period,
              periodStart: row['period_start']! as int,
              completedOn: row['completed_on']! as int,
              target: row['target']! as int,
              celebrated: row['celebrated'] == 1,
            ),
      ],
    );
  });

  // Insert-then-update rather than UPSERT, which older Android SQLite lacks.
  @override
  Future<void> addReadingTime(int day, String bookKey, int seconds) => _run(
    (db) => db.transaction((txn) async {
      await txn.insert('activity', {
        'day': day,
        'book_key': bookKey,
        'seconds': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      await txn.rawUpdate(
        'UPDATE activity SET seconds = seconds + ? '
        'WHERE day = ? AND book_key = ?',
        [seconds, day, bookKey],
      );
    }),
  );

  @override
  Future<void> addPage(int day, String bookKey, int page) => _run(
    (db) => db.insert('pages', {
      'day': day,
      'book_key': bookKey,
      'page': page,
    }, conflictAlgorithm: ConflictAlgorithm.ignore),
  );

  @override
  Future<void> addCompletedBook(String bookKey, String title, DateTime at) =>
      _run(
        (db) => db.insert('completed_books', {
          'book_key': bookKey,
          'title': title,
          'completed_at': at.millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.ignore),
      );

  @override
  Future<void> removeCompletedBook(int id) => _run(
    (db) => db.update(
      'completed_books',
      {'removed': 1},
      where: 'id = ?',
      whereArgs: [id],
    ),
  );

  @override
  Future<void> saveGoal(ReadingGoal goal) => _run(
    (db) => db.insert('goals', {
      'metric': goal.metric.name,
      'period': goal.period.name,
      'target': goal.target,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );

  @override
  Future<void> deleteGoal(GoalMetric metric, GoalPeriod period) => _run(
    (db) => db.delete(
      'goals',
      where: 'metric = ? AND period = ?',
      whereArgs: [metric.name, period.name],
    ),
  );

  @override
  Future<void> addGoalCompletion(GoalCompletion completion) => _run(
    (db) => db.insert('goal_completions', {
      'metric': completion.metric.name,
      'period': completion.period.name,
      'period_start': completion.periodStart,
      'completed_on': completion.completedOn,
      'target': completion.target,
    }, conflictAlgorithm: ConflictAlgorithm.ignore),
  );

  @override
  Future<void> markCelebrated(GoalCompletion completion) => _run(
    (db) => db.update(
      'goal_completions',
      {'celebrated': 1},
      where: 'metric = ? AND period = ? AND period_start = ?',
      whereArgs: [
        completion.metric.name,
        completion.period.name,
        completion.periodStart,
      ],
    ),
  );
}
