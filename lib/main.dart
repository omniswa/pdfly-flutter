import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfly/data/local/storage_janitor.dart';

import 'app.dart';
import 'core/constants/app_strings.dart';
import 'core/di/providers.dart';
import 'core/storage/file_store.dart';
import 'core/theme/app_theme.dart';
import 'data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final database = await AppDatabase.open();
    final documents = FileStore(
      (await getApplicationDocumentsDirectory()).path,
    );
    final cache = FileStore((await getApplicationCacheDirectory()).path);
    await StorageJanitor(database, documents, cache).sweep();
    runApp(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          databaseProvider.overrideWithValue(database),
          fileStoreProvider.overrideWithValue(documents),
          coverStoreProvider.overrideWithValue(cache),
        ],
        child: const PdflyApp(),
      ),
    );
  } on Exception catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stackTrace),
    );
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
