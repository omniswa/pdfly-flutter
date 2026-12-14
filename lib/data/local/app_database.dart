import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/my_books/data/local/my_books_schema.dart';
import 'db_schema.dart';

abstract final class AppDatabase {
  static const String _enableForeignKeys = 'PRAGMA foreign_keys = ON';

  static Future<Database> open() => _open(
    fileName: DbSchema.fileName,
    version: DbSchema.version,
    createStatements: DbSchema.createStatements,
    migrations: DbSchema.migrations,
  );

  static Future<Database> openMyBooks() => _open(
    fileName: MyBooksSchema.fileName,
    version: MyBooksSchema.version,
    createStatements: MyBooksSchema.createStatements,
    migrations: MyBooksSchema.migrations,
  );

  static Future<Database> _open({
    required String fileName,
    required int version,
    required List<String> createStatements,
    required Map<int, List<String>> migrations,
  }) async {
    final directory = await getDatabasesPath();
    return openDatabase(
      p.join(directory, fileName),
      version: version,
      onConfigure: (db) => db.execute(_enableForeignKeys),
      onCreate: (db, _) async {
        final batch = db.batch();
        for (final statement in createStatements) {
          batch.execute(statement);
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (var v = oldVersion + 1; v <= newVersion; v++) {
          for (final statement in migrations[v] ?? const <String>[]) {
            await db.execute(statement);
          }
        }
      },
    );
  }
}
