import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_config.dart';
import '../../core/storage/file_store.dart';
import 'cover_file_name.dart';
import 'db_schema.dart';

class StorageJanitor {
  const StorageJanitor(this._db, this._documents, this._cache);

  final Database _db;
  final FileStore _documents;
  final FileStore _cache;

  Future<void> sweep() async {
    for (final task in [_reconcileBooks, _sweepCovers, _removeLegacyCovers]) {
      try {
        await task();
      } on Exception catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
      }
    }
  }

  Future<void> _reconcileBooks() async {
    final rows = await _db.query(
      DbSchema.downloads,
      columns: [DbSchema.bookId, DbSchema.relativePath],
    );
    final referenced = <String>{};
    final missing = <int>[];
    for (final row in rows) {
      final file = _documents.resolve(row[DbSchema.relativePath]! as String);
      if (await file.exists()) {
        referenced.add(p.normalize(file.path));
      } else {
        missing.add(row[DbSchema.bookId]! as int);
      }
    }

    for (final id in missing) {
      await _db.delete(
        DbSchema.downloads,
        where: '${DbSchema.bookId} = ?',
        whereArgs: [id],
      );
    }

    final directory = _documents.directory(AppConfig.booksDirectory);
    if (!await directory.exists()) return;
    final entries = await directory.list().toList();
    for (final entity in entries) {
      if (entity is! File || referenced.contains(p.normalize(entity.path))) {
        continue;
      }
      // A download may have finished after the query above, or be about to
      // be recorded. Leave anything touched recently for the next launch.
      if (await _isResumable(entity) || await _isRecent(entity)) continue;
      await _deleteQuietly(entity);
    }
  }

  Future<bool> _isResumable(File file) async {
    final path = file.path;
    final isPartial =
        path.endsWith(AppConfig.partialSuffix) ||
        path.endsWith('${AppConfig.partialSuffix}${AppConfig.etagSuffix}');
    if (!isPartial) return false;
    try {
      final age = DateTime.now().difference(await file.lastModified());
      return age < AppConfig.partialMaxAge;
    } on FileSystemException {
      return false;
    }
  }

  /// True if the file changed within [AppConfig.orphanGrace], or if its age
  /// cannot be read (keeping it is the safe answer).
  Future<bool> _isRecent(File file) async {
    try {
      final age = DateTime.now().difference(await file.lastModified());
      return age < AppConfig.orphanGrace;
    } on FileSystemException {
      return true;
    }
  }

  /// Removes cover files no catalog row refers to (old versions, removed
  /// books) and stale temp files.
  Future<void> _sweepCovers() async {
    final directory = _cache.directory(AppConfig.coversDirectory);
    if (!await directory.exists()) return;

    final rows = await _db.query(
      DbSchema.books,
      columns: [DbSchema.id, DbSchema.bookVersion, DbSchema.cover],
    );
    final keep = {
      for (final row in rows)
        coverFileName(
          id: row[DbSchema.id]! as int,
          version: row[DbSchema.bookVersion]! as int,
          coverPath: row[DbSchema.cover]! as String,
        ),
    };

    final entries = await directory.list().toList();
    for (final entity in entries) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      final isTemp = name.endsWith(AppConfig.partialSuffix);
      if (!isTemp && keep.contains(name)) continue;
      // Covers prefetched during this launch are not in `keep` yet, and
      // in-flight temp files must not be pulled out from under a download.
      if (await _isRecent(entity)) continue;
      await _deleteQuietly(entity);
    }
  }

  Future<void> _removeLegacyCovers() async {
    final legacy = _documents.directory(AppConfig.coversDirectory);
    if (await legacy.exists()) await legacy.delete(recursive: true);
  }

  Future<void> _deleteQuietly(FileSystemEntity entity) async {
    try {
      await entity.delete();
    } on FileSystemException {
      // Retried on the next launch.
    }
  }
}
