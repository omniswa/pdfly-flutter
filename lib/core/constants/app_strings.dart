/// Every user-facing string, kept in one place so it can be localised later.
abstract final class AppStrings {
  static const String appTitle = 'PDFly';
  static const String searchHint = 'Search title or author';
  static const String openSearch = 'Open search';
  static const String closeSearch = 'Close search';
  static const String filterSort = 'Filter and sort';
  static const String filterBy = 'FILTER BY';
  static const String sortBy = 'SORT BY';
  static const String filterAll = 'All';
  static const String filterDownloaded = 'Downloaded';
  static const String filterReading = 'Reading';
  static const String filterUpdates = 'Updates';
  static const String sortCatalog = 'Catalog order';
  static const String sortTitle = 'Title';
  static const String sortAuthor = 'Author';

  static const String badgeNotDownloaded = 'Not downloaded';
  static const String badgeDownloading = 'Downloading';
  static const String badgeDownloaded = 'Downloaded';
  static const String badgeUpdate = 'Update';

  static const String offlineBanner =
      'Showing your saved library. Could not check for updates.';
  static const String emptyCatalog = 'The library is empty.';
  static const String noMatches = 'No books match your search.';
  static const String retry = 'Retry';

  static const String errorNetwork =
      'No connection. Check your internet and try again.';
  static const String errorServer =
      'The server could not deliver this request.';
  static const String errorFormat = 'The library data could not be read.';
  static const String errorStorage = 'Could not save to device storage.';
  static const String errorInvalidDocument =
      'The downloaded file is not a valid PDF.';
  static const String errorUnknown = 'Something went wrong.';
  static const String errorStartup =
      'The app could not start. Please restart it.';

  static const String updateTitle = 'New version available';
  static const String updateNow = 'Download update';
  static const String openCurrent = 'Open saved copy';
  static const String removeDownload = 'Remove download';

  static const String back = 'Back';
  static const String contents = 'Contents';
  static const String nightMode = 'Night mode';
  static const String originalMode = 'Original mode';
  static const String continuousMode = 'Continuous scroll';
  static const String pagedMode = 'Page-by-page';
  static const String pageSpacing = 'Page spacing';
  static const String openFailed = 'This PDF could not be opened.';
  static const String redownload = 'Delete and go back';

  static String pageOf(int page, int total) => '$page / $total';
  static String percent(double fraction) => '${(fraction * 100).floor()}%';
  static String bookLabel(String title, String author, String status) =>
      '$title by $author. $status';
}
