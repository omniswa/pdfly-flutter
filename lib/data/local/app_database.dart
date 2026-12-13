import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'db_schema.dart';

abstract final class AppDatabase {
  static const String _enableForeignKeys = 'PRAGMA foreign_keys = ON';

  static Future<Database> open() async {
    final directory = await getDatabasesPath();
    return openDatabase(
      p.join(directory, DbSchema.fileName),
      version: DbSchema.version,
      onConfigure: (db) => db.execute(_enableForeignKeys),
      onCreate: (db, _) async {
        final batch = db.batch();
        for (final statement in DbSchema.createStatements) {
          batch.execute(statement);
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        for (var v = oldVersion + 1; v <= newVersion; v++) {
          for (final statement in DbSchema.migrations[v] ?? const <String>[]) {
            await db.execute(statement);
          }
        }
      },
    );
  }
}
