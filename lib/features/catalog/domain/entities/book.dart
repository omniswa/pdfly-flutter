import 'package:flutter/foundation.dart';

@immutable
class Book {
  const Book({
    required this.id,
    required this.version,
    required this.date,
    required this.author,
    required this.title,
    required this.coverPath,
    required this.filePath,
  });

  final int id;
  final int version;
  final String date;
  final String author;
  final String title;
  final String coverPath;
  final String filePath;

  @override
  bool operator ==(Object other) =>
      other is Book &&
      other.id == id &&
      other.version == version &&
      other.date == date &&
      other.author == author &&
      other.title == title &&
      other.coverPath == coverPath &&
      other.filePath == filePath;

  @override
  int get hashCode =>
      Object.hash(id, version, date, author, title, coverPath, filePath);
}
