import 'package:sqflite/sqflite.dart';

import '../../../../data/local/db_guard.dart';
import '../../../../data/local/db_schema.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/library_book.dart';
import '../models/book_model.dart';

class CatalogLocalDataSource {
  const CatalogLocalDataSource(this._db);

  static const String _downloadVersion = 'download_version';

  final Database _db;

  Future<List<LibraryBook>> readAll() => guardDb(() async {
    const query =
        '''
      SELECT b.*,
             d.${DbSchema.bookVersion} AS $_downloadVersion,
             d.${DbSchema.relativePath},
             r.${DbSchema.progress},
             r.${DbSchema.lastReadAt}
      FROM ${DbSchema.books} b
      LEFT JOIN ${DbSchema.downloads} d ON d.${DbSchema.bookId} = b.${DbSchema.id}
      LEFT JOIN ${DbSchema.readingStates} r ON r.${DbSchema.bookId} = b.${DbSchema.id}
      WHERE b.${DbSchema.isListed} = 1 OR d.${DbSchema.bookId} IS NOT NULL
      ORDER BY b.${DbSchema.sortOrder}
    ''';
    final rows = await _db.rawQuery(query);
    return [
      for (final row in rows)
        LibraryBook(
          book: BookModel.fromRow(row),
          download: switch (row[_downloadVersion]) {
            final int version => DownloadRecord(
              version: version,
              relativePath: row[DbSchema.relativePath]! as String,
            ),
            _ => null,
          },
          progress: (row[DbSchema.progress] as num?)?.toDouble(),
          lastReadAt: switch (row[DbSchema.lastReadAt]) {
            final int timestamp => DateTime.fromMillisecondsSinceEpoch(
              timestamp,
            ),
            _ => null,
          },
        ),
    ];
  });

  Future<void> replaceCatalog(List<Book> books) => guardDb(
    () => _db.transaction((txn) async {
      await txn.update(DbSchema.books, {DbSchema.isListed: 0});
      for (final (index, book) in books.indexed) {
        final row = BookModel.toRow(book, sortOrder: index);
        final updated = await txn.update(
          DbSchema.books,
          row,
          where: '${DbSchema.id} = ?',
          whereArgs: [book.id],
        );
        if (updated == 0) await txn.insert(DbSchema.books, row);
      }

      await txn.delete(
        DbSchema.books,
        where:
            '${DbSchema.isListed} = 0 '
            'AND ${DbSchema.id} NOT IN '
            '(SELECT ${DbSchema.bookId} FROM ${DbSchema.downloads}) '
            'AND ${DbSchema.id} NOT IN '
            '(SELECT ${DbSchema.bookId} FROM ${DbSchema.readingStates})',
      );
    }),
  );

  Future<DownloadRecord?> findDownload(int bookId) => guardDb(() async {
    final rows = await _db.query(
      DbSchema.downloads,
      where: '${DbSchema.bookId} = ?',
      whereArgs: [bookId],
    );
    if (rows.isEmpty) return null;
    return DownloadRecord(
      version: rows.first[DbSchema.bookVersion]! as int,
      relativePath: rows.first[DbSchema.relativePath]! as String,
    );
  });

  Future<void> saveDownload(int bookId, DownloadRecord record) => guardDb(
    () => _db.insert(DbSchema.downloads, {
      DbSchema.bookId: bookId,
      DbSchema.bookVersion: record.version,
      DbSchema.relativePath: record.relativePath,
      DbSchema.downloadedAt: DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );

  Future<void> deleteDownload(int bookId) => guardDb(
    () => _db.delete(
      DbSchema.downloads,
      where: '${DbSchema.bookId} = ?',
      whereArgs: [bookId],
    ),
  );
}
