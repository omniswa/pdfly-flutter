import 'dart:convert';

import '../../../../core/constants/app_config.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/network/http_downloader.dart';
import '../../domain/entities/book.dart';
import '../models/book_model.dart';

class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this._http);

  final HttpDownloader _http;

  /// Malformed entries are skipped so one bad record cannot hide the library.
  Future<List<Book>> fetch() async {
    final bytes = await _http.getBytes(AppConfig.baseUri.resolve(AppConfig.catalogPath));
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException catch (e) {
      throw DataFormatException(e);
    }
    if (decoded is! List) throw const DataFormatException('catalog is not an array');

    final byId = <int, Book>{};
    for (final entry in decoded) {
      try {
        final book = BookModel.fromJson(entry);
        byId[book.id] = book;
      } on DataFormatException {
        continue;
      }
    }
    if (byId.isEmpty && decoded.isNotEmpty) {
      throw const DataFormatException('no valid catalog entries');
    }
    return byId.values.toList(growable: false);
  }
}
