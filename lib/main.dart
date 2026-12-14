import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/constants/app_strings.dart';
import 'core/di/providers.dart';
import 'core/storage/file_store.dart';
import 'core/theme/app_theme.dart';
import 'data/local/app_database.dart';
import 'data/local/storage_janitor.dart';
import 'features/reading_stats/reading_stats.dart';

void _report(Object error, StackTrace stackTrace) {
  FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stackTrace),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  PlatformDispatcher.instance.onError = (error, stack) {
    _report(error, stack);
    return true;
  };

  try {
    final database = await AppDatabase.open();
    final myBooksDatabase = await AppDatabase.openMyBooks();
    final documents = FileStore(
      (await getApplicationDocumentsDirectory()).path,
    );
    final cache = FileStore((await getApplicationCacheDirectory()).path);
    runApp(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          databaseProvider.overrideWithValue(database),
          myBooksDatabaseProvider.overrideWithValue(myBooksDatabase),
          fileStoreProvider.overrideWithValue(documents),
          coverStoreProvider.overrideWithValue(cache),
          ...readingStatsOverrides,
        ],
        child: const PdflyApp(),
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(StorageJanitor(database, documents, cache).sweep()),
    );
  } catch (error, stackTrace) {
    _report(error, stackTrace);
    runApp(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(child: Text(AppStrings.errorStartup)),
        ),
      ),
    );
  }
}
