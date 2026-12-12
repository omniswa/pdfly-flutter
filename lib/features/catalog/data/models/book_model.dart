import '../../../../core/error/app_exception.dart';
import '../../../../data/local/db_schema.dart';
import '../../domain/entities/book.dart';

/// Maps [Book] to and from JSON and SQLite rows.
abstract final class BookModel {
  static const String _id = 'id';
  static const String _version = 'version';
  static const String _date = 'date';
  static const String _author = 'author';
  static const String _title = 'title';
  static const String _cover = 'cover';
  static const String _file = 'file';

  static Book fromJson(Object? json) {
    if (json
        case {
          _id: final int id,
          _version: final int version,
          _date: final String date,
          _author: final String author,
          _title: final String title,
          _cover: final String cover,
          _file: final String file,
        } when cover.isNotEmpty && file.isNotEmpty) {
      return Book(
        id: id,
        version: version,
        date: date,
        author: author,
        title: title,
        coverPath: cover,
        filePath: file,
      );
    }
    throw DataFormatException(json);
  }

  static Book fromRow(Map<String, Object?> row) => Book(
        id: row[DbSchema.id]! as int,
        version: row[DbSchema.bookVersion]! as int,
        date: row[DbSchema.date]! as String,
        author: row[DbSchema.author]! as String,
        title: row[DbSchema.title]! as String,
        coverPath: row[DbSchema.cover]! as String,
        filePath: row[DbSchema.file]! as String,
      );

  static Map<String, Object?> toRow(Book book, {required int sortOrder}) => {
        DbSchema.id: book.id,
        DbSchema.bookVersion: book.version,
        DbSchema.date: book.date,
        DbSchema.author: book.author,
        DbSchema.title: book.title,
        DbSchema.cover: book.coverPath,
        DbSchema.file: book.filePath,
        DbSchema.sortOrder: sortOrder,
        DbSchema.isListed: 1,
      };
}
