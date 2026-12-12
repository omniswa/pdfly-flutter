import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:pdfly/core/network/cancel_token.dart';

import '../constants/app_config.dart';
import '../error/app_exception.dart';

typedef ProgressCallback = void Function(double? fraction);

class HttpDownloader {
  HttpDownloader(this._client);

  static const String _acceptEncoding = 'accept-encoding';
  static const String _identity = 'identity';
  static const String _cacheControl = 'cache-control';
  static const String _noCache = 'no-cache';

  final http.Client _client;

  Future<List<int>> getBytes(Uri uri) => _guard(() async {
    final response = await _client
        .get(uri, headers: const {_cacheControl: _noCache})
        .timeout(AppConfig.requestTimeout);
    _ensureOk(response.statusCode, uri);
    return response.bodyBytes;
  });

  Future<void> downloadToFile(
    Uri uri,
    File target, {
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
    bool Function(List<int> header)? validateHeader,
  }) => _guard(() async {
    final partial = File('${target.path}${AppConfig.partialSuffix}');
    await target.parent.create(recursive: true);
    IOSink? sink;
    try {
      final request = http.Request('GET', uri)
        ..headers[_acceptEncoding] = _identity;
      final send = _client.send(request).timeout(AppConfig.requestTimeout);
      if (cancelToken != null) {
        unawaited(
          send
              .then((response) async {
                if (cancelToken.isCancelled) {
                  await response.stream.listen((_) {}).cancel();
                }
              })
              .catchError((Object _) {}),
        );
      }
      final response = cancelToken == null
          ? await send
          : await Future.any<http.StreamedResponse>([
              send,
              cancelToken.whenCancelled.then(
                (_) => throw const CancelledException(),
              ),
            ]);
      _ensureOk(response.statusCode, uri);
      if (cancelToken?.isCancelled ?? false) {
        await response.stream.listen((_) {}).cancel();
        throw const CancelledException();
      }

      final total = response.contentLength;
      final header = <int>[];
      var received = 0;
      sink = partial.openWrite();
      final output = sink;
      final transfer = Completer<void>();
      late StreamSubscription<List<int>> subscription;
      subscription = response.stream
          .timeout(AppConfig.downloadIdleTimeout)
          .listen(
            (chunk) {
              subscription.pause();
              () async {
                try {
                  if (cancelToken?.isCancelled ?? false) {
                    throw const CancelledException();
                  }
                  if (header.length < _headerLength) {
                    header.addAll(chunk.take(_headerLength - header.length));
                  }
                  output.add(chunk);
                  await output.flush();
                  if (cancelToken?.isCancelled ?? false) {
                    throw const CancelledException();
                  }
                  received += chunk.length;
                  onProgress?.call(
                    total == null || total == 0
                        ? null
                        : (received / total).clamp(0.0, 1.0),
                  );
                } catch (error, stackTrace) {
                  if (!transfer.isCompleted) {
                    transfer.completeError(error, stackTrace);
                  }
                } finally {
                  if (!transfer.isCompleted) subscription.resume();
                }
              }();
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!transfer.isCompleted) {
                transfer.completeError(error, stackTrace);
              }
            },
            onDone: () {
              if (!transfer.isCompleted) transfer.complete();
            },
            cancelOnError: true,
          );

      if (cancelToken != null) {
        unawaited(
          cancelToken.whenCancelled.then((_) async {
            if (!transfer.isCompleted) {
              await subscription.cancel();
              if (!transfer.isCompleted) {
                transfer.completeError(const CancelledException());
              }
            }
          }),
        );
      }

      await transfer.future;
      await sink.close();
      sink = null;

      if (total != null && received != total) {
        throw NetworkException('truncated: $uri');
      }
      if (validateHeader != null && !validateHeader(header)) {
        throw InvalidDocumentException(uri);
      }

      if (cancelToken?.isCancelled ?? false) throw const CancelledException();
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
