abstract final class AppStrings {
  static const String appTitle = 'PDFly';
  static const String searchHint = 'Search title or author';
  static const String library = 'Library';
  static const String continueReading = 'Continue reading';
  static const String lastOpened = 'LAST OPENED';
  static const String continueButton = 'Continue';
  static const String openSearch = 'Open search';
  static const String closeSearch = 'Close search';
  static const String sortBy = 'SORT BY';
  static const String filterAll = 'All';
  static const String filterDownloaded = 'Downloaded';
  static const String filterReading = 'Reading';
  static const String filterFinished = 'Finished';
  static const String filterUpdates = 'Updates';
  static const String sortNewest = 'Newest';
  static const String sortOldest = 'Oldest';
  static const String sortTitle = 'Title';
  static const String sortAuthor = 'Author';
  static const String sortLastRead = 'Last read';
  static const String myBooks = 'My Books';

  static const String searchMyBooksHint = 'Search title';
  static const String importPdf = 'Import PDF';
  static const String emptyMyBooks = 'Import your own PDFs to read them here.';
  static const String rename = 'Rename';
  static const String save = 'Save';
  static const String removeFromMyBooks = 'Remove from My Books';
  static const String removeMyBookTitle = 'Remove book?';
  static const String fileMissing = 'That file is gone, so it was removed.';
  static const String untitled = 'Untitled';
  static const String errorPassword = 'This PDF is password-protected.';

  static String removeMyBookBody(String title) =>
      'The imported copy of "$title" and its reading progress are deleted. '
      'The original file on your device is not touched.';
  static String importing(int current, int total) =>
      'Importing $current of $total';
  static String myBookLabel(String title, String added) =>
      '$title. Added $added';
  static String importedCount(int count) => '$count imported';
  static String duplicateCount(int count) => '$count already in My Books';
  static String invalidCount(int count) => '$count not a valid PDF';
  static String protectedCount(int count) => '$count password-protected';
  static String failedCount(int count) => '$count could not be saved';

  static const String badgeNotDownloaded = 'Not downloaded';
  static const String badgeDownloading = 'Downloading';
  static const String badgeDownloaded = 'Downloaded';
  static const String badgeUpdate = 'Update';

  static const String offlineBanner = 'Offline, showing your saved library.';
  static const String emptyCatalog = 'The library is empty.';
  static const String noMatches = 'No books found.';
  static const String retry = 'Retry';

  static const String errorNetwork =
      'Offline, check your internet and try again.';
  static const String errorServer =
      'The server could not deliver this request.';
  static const String errorFormat = 'The library data could not be read.';
  static const String errorStorage = 'Could not save to device storage.';
  static const String errorInvalidDocument =
      'The downloaded file is not a valid PDF.';
  static const String errorUnknown = 'Something went wrong.';
  static const String errorStartup = 'The app could not start. Please restart.';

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
  static const String redownload = 'Delete and redownload';

  static const String cancel = 'Cancel';
  static const String cancelling = 'Cancelling…';
  static const String remove = 'Remove';
  static const String preparingDownload = 'Please wait…';
  static const String downloadingUnknownSize = 'Downloading…';
  static String downloading(double fraction) =>
      'Downloading… ${percent(fraction)}';
  static String downloadSize(String received, String? total) =>
      total == null ? '$received downloaded' : '$received of $total';

  static const String storageTitle = 'Storage Used';
  static const String removeAllDownloads = 'Remove downloads';
  static const String removeAllTitle = 'Remove downloads?';
  static const String removeAllBody =
      'Downloaded books will be removed, but your reading progress will be preserved.';
  static const String moreOptions = 'See more options';
  static const String moreOptionsTitle = 'More options';
  static const String settings = 'Settings';
  static const String helpFeedback = 'Help & feedback';
  static const String about = 'About';
  static const String comingSoon = 'Coming soon';

  static String storageSummary(int count, String size) => count == 0
      ? 'No downloaded books'
      : '$count ${count == 1 ? 'book' : 'books'} · $size';

  static String pageOf(int page, int total) => '$page / $total';
  static String percent(double fraction) => '${(fraction * 100).floor()}%';
  static String bookLabel(String title, String author, String status) =>
      '$title by $author. $status';
}
