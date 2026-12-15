abstract final class AppConfig {
  static final Uri baseUri = Uri.parse('https://omniswa.github.io/pdfly/');
  static const String catalogPath = 'books.json';

  static const Duration requestTimeout = Duration(seconds: 20);
  static const Duration downloadIdleTimeout = Duration(seconds: 30);
  static const int coverPrefetchConcurrency = 3;

  static const String booksDirectory = 'books';
  static const String coversDirectory = 'covers';
  static const String myBooksDirectory = 'my_books/files';
  static const String myCoversDirectory = 'my_books/covers';
  static const String partialSuffix = '.part';
  static const String versionQueryKey = 'v';

  static const String etagSuffix = '.etag';
  static const Duration partialMaxAge = Duration(days: 7);
  static const Duration orphanGrace = Duration(minutes: 10);
}

abstract final class ReaderConfig {
  static const double minPageSpacing = 0;
  static const double maxPageSpacing = 48;
  static const double defaultPageSpacing = 12;
  static const int spacingDivisions = 24;
  static const double pagedMargin = 8;

  static const Duration saveMaxWait = Duration(seconds: 3);
  static const Duration saveDebounce = Duration(milliseconds: 600);
  static const Duration relayoutSettle = Duration(milliseconds: 80);
  static const Duration toolbarAnimation = Duration(milliseconds: 220);
  static const Duration jumpAnimation = Duration(milliseconds: 250);
  static const Duration captureThrottle = Duration(milliseconds: 100);
}
