import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../data/local/db_guard.dart';
import '../../../../data/local/db_schema.dart';
import '../local/my_books_schema.dart';

@immutable
class MyBookRecord {
  const MyBookRecord({
    required this.id,
    required this.title,
    required this.fileName,
    required this.sizeBytes,
    required this.addedAt,
    this.coverName,
    this.progress,
    this.lastReadAt,
  });

  final int id;
  final String title;
  final String fileName;
  final String? coverName;
  final int sizeBytes;
  final DateTime addedAt;
  final double? progress;
  final DateTime? lastReadAt;
}

class MyBooksLocalDataSource {
  const MyBooksLocalDataSource(this._db);

  final Database _db;

  static const String _byId = '${DbSchema.id} = ?';

  Future<List<MyBookRecord>> readAll() => guardDb(() async {
    const query =
        '''
      SELECT b.*, r.${DbSchema.progress}, r.${DbSchema.lastReadAt}
      FROM ${MyBooksSchema.books} b
      LEFT JOIN ${DbSchema.readingStates} r
        ON r.${DbSchema.bookId} = b.${DbSchema.id}
    ''';
    final rows = await _db.rawQuery(query);
    return [for (final row in rows) _fromRow(row)];
  });

  Future<MyBookRecord?> find(int id) => guardDb(() async {
    final rows = await _db.query(
      MyBooksSchema.books,
      where: _byId,
      whereArgs: [id],
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  });

  Future<List<String>> fileNamesOfSize(int sizeBytes) => guardDb(() async {
    final rows = await _db.query(
      MyBooksSchema.books,
      columns: [MyBooksSchema.fileNameColumn],
      where: '${MyBooksSchema.sizeBytes} = ?',
      whereArgs: [sizeBytes],
    );
    return [
      for (final row in rows) row[MyBooksSchema.fileNameColumn]! as String,
    ];
  });

  Future<int> insert({
    required String title,
    required String fileName,
    required String? coverName,
    required int sizeBytes,
    required DateTime addedAt,
  }) => guardDb(
    () => _db.insert(MyBooksSchema.books, {
      DbSchema.title: title,
      MyBooksSchema.fileNameColumn: fileName,
      MyBooksSchema.coverName: coverName,
      MyBooksSchema.sizeBytes: sizeBytes,
      MyBooksSchema.addedAt: addedAt.millisecondsSinceEpoch,
    }),
  );

  Future<int?> idOfFile(String fileName) => guardDb(() async {
    final rows = await _db.query(
      MyBooksSchema.books,
      columns: [DbSchema.id],
      where: '${MyBooksSchema.fileNameColumn} = ?',
      whereArgs: [fileName],
    );
    return rows.isEmpty ? null : rows.first[DbSchema.id]! as int;
  });

  Future<void> rename(int id, String title) => guardDb(
    () => _db.update(
      MyBooksSchema.books,
      {DbSchema.title: title},
      where: _byId,
      whereArgs: [id],
    ),
  );

  Future<void> delete(int id) => guardDb(
    () => _db.delete(MyBooksSchema.books, where: _byId, whereArgs: [id]),
  );

  static MyBookRecord _fromRow(Map<String, Object?> row) => MyBookRecord(
    id: row[DbSchema.id]! as int,
    title: row[DbSchema.title]! as String,
    fileName: row[MyBooksSchema.fileNameColumn]! as String,
    coverName: row[MyBooksSchema.coverName] as String?,
    sizeBytes: row[MyBooksSchema.sizeBytes]! as int,
    addedAt: DateTime.fromMillisecondsSinceEpoch(
      row[MyBooksSchema.addedAt]! as int,
    ),
    progress: (row[DbSchema.progress] as num?)?.toDouble(),
    lastReadAt: switch (row[DbSchema.lastReadAt]) {
      final int timestamp => DateTime.fromMillisecondsSinceEpoch(timestamp),
      _ => null,
    },
  );
}
