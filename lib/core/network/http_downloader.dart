import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/app_config.dart';
import '../error/app_exception.dart';

typedef ProgressCallback = void Function(double? fraction);

/// Thin HTTP wrapper that maps transport errors to [AppException]s and writes
/// downloads atomically (temporary file first, rename on success).
class HttpDownloader {
  HttpDownloader(this._client);

  static const String _acceptEncoding = 'accept-encoding';
  static const String _identity = 'identity';
  static const String _cacheControl = 'cache-control';
  static const String _noCache = 'no-cache';

  final http.Client _client;

  Future<List<int>> getBytes(Uri uri) => _guard(() async {
        final response = await _client
            .get(uri, headers: const {_cacheControl: _noCache}).timeout(AppConfig.requestTimeout);
        _ensureOk(response.statusCode, uri);
        return response.bodyBytes;
      });

  Future<void> downloadToFile(
    Uri uri,
    File target, {
    ProgressCallback? onProgress,
    bool Function(List<int> header)? validateHeader,
  }) =>
      _guard(() async {
        final partial = File('${target.path}${AppConfig.partialSuffix}');
        await target.parent.create(recursive: true);
        IOSink? sink;
        try {
          // Identity encoding keeps Content-Length equal to the bytes received.
          final request = http.Request('GET', uri)..headers[_acceptEncoding] = _identity;
          final response = await _client.send(request).timeout(AppConfig.requestTimeout);
          _ensureOk(response.statusCode, uri);

          final total = response.contentLength;
          final header = <int>[];
          var received = 0;
          sink = partial.openWrite();
          await for (final chunk in response.stream.timeout(AppConfig.downloadIdleTimeout)) {
            if (header.length < _headerLength) {
              header.addAll(chunk.take(_headerLength - header.length));
            }
            sink.add(chunk);
            // Applies back-pressure so large books are never buffered in memory.
            await sink.flush();
            received += chunk.length;
            onProgress?.call(total == null || total == 0 ? null : (received / total).clamp(0.0, 1.0));
          }
          await sink.close();
          sink = null;

          if (total != null && received != total) throw NetworkException('truncated: $uri');
          if (validateHeader != null && !validateHeader(header)) {
            throw InvalidDocumentException(uri);
          }
          await partial.rename(target.path);
        } finally {
          await _closeQuietly(sink);
          if (await partial.exists()) await partial.delete();
        }
      });

  static const int _headerLength = 1024;

  Future<void> _closeQuietly(IOSink? sink) async {
    try {
      await sink?.close();
    } on FileSystemException {
      // The original error is already propagating; nothing useful to add.
    }
  }

  void _ensureOk(int status, Uri uri) {
    if (status != HttpStatus.ok) throw ServerException('HTTP $status for $uri');
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException {
      rethrow;
    } on TimeoutException catch (e) {
      throw NetworkException(e);
    } on SocketException catch (e) {
      throw NetworkException(e);
    } on HandshakeException catch (e) {
      throw NetworkException(e);
    } on HttpException catch (e) {
      throw NetworkException(e);
    } on http.ClientException catch (e) {
      throw NetworkException(e);
    } on FileSystemException catch (e) {
      throw StorageException(e);
    }
  }
}
