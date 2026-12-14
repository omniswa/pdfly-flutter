import '../../../../data/local/db_schema.dart';

abstract final class MyBooksSchema {
  static const String fileName = 'my_books.db';
  static const int version = 1;
  static const Map<int, List<String>> migrations = {};

  static const String books = 'my_books';

  static const String fileNameColumn = 'file_name';
  static const String coverName = 'cover_name';
  static const String sizeBytes = 'size_bytes';
  static const String addedAt = 'added_at';

  static const List<String> createStatements = [
    '''
    CREATE TABLE $books (
      ${DbSchema.id} INTEGER PRIMARY KEY AUTOINCREMENT,
      ${DbSchema.title} TEXT NOT NULL,
      $fileNameColumn TEXT NOT NULL UNIQUE,
      $coverName TEXT,
      $sizeBytes INTEGER NOT NULL,
      $addedAt INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE ${DbSchema.readingStates} (
      ${DbSchema.bookId} INTEGER PRIMARY KEY
        REFERENCES $books(${DbSchema.id}) ON DELETE CASCADE,
      ${DbSchema.page} INTEGER NOT NULL,
      ${DbSchema.anchorX} REAL NOT NULL,
      ${DbSchema.anchorY} REAL NOT NULL,
      ${DbSchema.zoom} REAL NOT NULL,
      ${DbSchema.totalPages} INTEGER NOT NULL,
      ${DbSchema.progress} REAL NOT NULL,
      ${DbSchema.lastReadAt} INTEGER NOT NULL
    )''',
  ];
}
