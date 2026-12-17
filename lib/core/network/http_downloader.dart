import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/app_config.dart';
import '../error/app_exception.dart';
import 'cancel_token.dart';
import 'download_progress.dart';

typedef ProgressCallback = void Function(DownloadProgress progress);

class HttpDownloader {
  HttpDownloader(this._client);

  static const String _acceptEncoding = 'accept-encoding';
  static const String _identity = 'identity';
  static const String _cacheControl = 'cache-control';
  static const String _noCache = 'no-cache';
  static const String _range = 'range';
  static const String _ifRange = 'if-range';
  static const String _etag = 'etag';
  static const String _contentRange = 'content-range';
  static const int _headerLength = 1024;
  static const int _flushThreshold = 256 * 1024;

  static final RegExp _rangeStart = RegExp(r'^bytes (\d+)-');

  final http.Client _client;

  Future<List<int>> getBytes(Uri uri) => _guard(() async {
    final response = await _client
        .get(uri, headers: const {_cacheControl: _noCache})
        .timeout(AppConfig.requestTimeout);
    if (response.statusCode != HttpStatus.ok) {
      throw ServerException('HTTP ${response.statusCode} for $uri');
    }
    return response.bodyBytes;
  });

  Future<void> downloadToFile(
    Uri uri,
    File target, {
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
    bool Function(List<int> header)? validateHeader,
    bool resume = false,
  }) => _guard(() async {
    final partial = File('${target.path}${AppConfig.partialSuffix}');
    final meta = File('${partial.path}${AppConfig.etagSuffix}');
    await target.parent.create(recursive: true);

    IOSink? sink;
    try {
      var offset = 0;
      String? etag;
      if (resume) (offset, etag) = await _readPartial(partial, meta);

      var response = await _send(uri, offset, etag, cancelToken);
      if (offset > 0 &&
          response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await _discardBody(response);
        offset = 0;
        response = await _send(uri, 0, null, cancelToken);
      }

      final isPartial = response.statusCode == HttpStatus.partialContent;
      if (response.statusCode != HttpStatus.ok && !isPartial) {
        await _discardBody(response);
        throw ServerException('HTTP ${response.statusCode} for $uri');
      }
      if (isPartial) {
        final start = _rangeStart.firstMatch(
          response.headers[_contentRange] ?? '',
        );
        if (offset == 0 || start == null || int.parse(start[1]!) != offset) {
          await _discardBody(response);
          throw ServerException('unexpected range response for $uri');
        }
      } else {
        offset = 0;
        if (resume) {
          final fresh = response.headers[_etag];
          if (fresh == null) {
            await _deleteQuietly(meta);
          } else {
            await meta.writeAsString(fresh);
          }
        }
      }

      final remaining = response.contentLength;
      final total = remaining == null ? null : offset + remaining;
      var received = offset;
      var unflushed = 0;
      void report() => onProgress?.call(
        DownloadProgress(receivedBytes: received, totalBytes: total),
      );

      final output = partial.openWrite(
        mode: isPartial ? FileMode.append : FileMode.write,
      );
      sink = output;
      report();
      await for (final chunk in response.stream.timeout(
        AppConfig.downloadIdleTimeout,
      )) {
        if (cancelToken?.isCancelled ?? false) {
          throw const CancelledException();
        }
        output.add(chunk);
        received += chunk.length;
        unflushed += chunk.length;
        report();
        if (unflushed >= _flushThreshold) {
          await output.flush();
          unflushed = 0;
        }
      }
      await output.close();
      sink = null;

      if (cancelToken?.isCancelled ?? false) throw const CancelledException();
      if (total != null && received != total) {
        throw NetworkException('truncated: $uri');
      }
      if (validateHeader != null &&
          !validateHeader(await _readHeader(partial))) {
        throw InvalidDocumentException(uri);
      }

      await partial.rename(target.path);
      await _deleteQuietly(meta);
    } catch (error) {
      await _closeQuietly(sink);
      if (!resume || !_isTransient(error)) {
        await _deleteQuietly(partial);
        await _deleteQuietly(meta);
      }
      rethrow;
    }
  });

  Future<http.StreamedResponse> _send(
    Uri uri,
    int offset,
    String? etag,
    CancelToken? cancelToken,
  ) {
    final request = http.AbortableRequest(
      'GET',
      uri,
      abortTrigger: cancelToken?.whenCancelled,
    )..headers[_acceptEncoding] = _identity;
    if (offset > 0 && etag != null) {
      request.headers[_range] = 'bytes=$offset-';
      request.headers[_ifRange] = etag;
    }
    return _client.send(request).timeout(AppConfig.requestTimeout);
  }

  Future<(int, String?)> _readPartial(File partial, File meta) async {
    if (!await partial.exists() || !await meta.exists()) return (0, null);
    final etag = (await meta.readAsString()).trim();
    final length = await partial.length();
    return etag.isEmpty || length == 0 ? (0, null) : (length, etag);
  }

  Future<List<int>> _readHeader(File file) async {
    final handle = await file.open();
    try {
      return await handle.read(_headerLength);
    } finally {
      await handle.close();
    }
  }

  Future<void> _discardBody(http.StreamedResponse response) =>
      response.stream.listen((_) {}).cancel();

  Future<void> _closeQuietly(IOSink? sink) async {
    try {
      await sink?.close();
    } on FileSystemException {
      // The original error is already propagating.
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // The janitor sweeps leftovers on the next launch.
    }
  }

  static bool _isTransient(Object error) =>
      error is CancelledException ||
      error is NetworkException ||
      error is TimeoutException ||
      error is SocketException ||
      error is HandshakeException ||
      error is HttpException ||
      error is http.ClientException;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException {
      rethrow;
    } on http.RequestAbortedException {
      throw const CancelledException();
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
