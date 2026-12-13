abstract final class DbSchema {
  static const String fileName = 'pdfly.db';
  static const int version = 1;
  static const Map<int, List<String>> migrations = {};

  static const String books = 'books';
  static const String downloads = 'downloads';
  static const String readingStates = 'reading_states';
  static const String preferences = 'preferences';

  static const String id = 'id';
  static const String bookId = 'book_id';
  static const String bookVersion = 'version';
  static const String date = 'date';
  static const String author = 'author';
  static const String title = 'title';
  static const String cover = 'cover';
  static const String file = 'file';
  static const String sortOrder = 'sort_order';
  static const String isListed = 'is_listed';
  static const String relativePath = 'relative_path';
  static const String downloadedAt = 'downloaded_at';
  static const String page = 'page';
  static const String anchorX = 'anchor_x';
  static const String anchorY = 'anchor_y';
  static const String zoom = 'zoom';
  static const String totalPages = 'total_pages';
  static const String progress = 'progress';
  static const String lastReadAt = 'last_read_at';
  static const String key = 'key';
  static const String value = 'value';

  static const List<String> createStatements = [
    '''
    CREATE TABLE $books (
      $id INTEGER PRIMARY KEY,
      $bookVersion INTEGER NOT NULL,
      $date TEXT NOT NULL,
      $author TEXT NOT NULL,
      $title TEXT NOT NULL,
      $cover TEXT NOT NULL,
      $file TEXT NOT NULL,
      $sortOrder INTEGER NOT NULL,
      $isListed INTEGER NOT NULL DEFAULT 1
    )''',
    '''
    CREATE TABLE $downloads (
      $bookId INTEGER PRIMARY KEY REFERENCES $books($id) ON DELETE CASCADE,
      $bookVersion INTEGER NOT NULL,
      $relativePath TEXT NOT NULL,
      $downloadedAt INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE $readingStates (
      $bookId INTEGER PRIMARY KEY REFERENCES $books($id) ON DELETE CASCADE,
      $page INTEGER NOT NULL,
      $anchorX REAL NOT NULL,
      $anchorY REAL NOT NULL,
      $zoom REAL NOT NULL,
      $totalPages INTEGER NOT NULL,
      $progress REAL NOT NULL,
      $lastReadAt INTEGER NOT NULL
    )''',
    '''
    CREATE TABLE $preferences (
      $key TEXT PRIMARY KEY,
      $value TEXT NOT NULL
    )''',
  ];
}
