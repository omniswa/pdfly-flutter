import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/storage/file_store.dart';
import '../../domain/entities/my_book.dart';
import '../../domain/entities/pdf_import.dart';
import '../../domain/repositories/my_books_repository.dart';
import '../../domain/services/pdf_services.dart';
import '../datasources/my_books_local_data_source.dart';

class MyBooksRepositoryImpl implements MyBooksRepository {
  MyBooksRepositoryImpl(this._local, this._files, this._inspector);

  static const String _pdfSignature = '%PDF-';
  static const int _headerLength = 1024;
  static const int _compareChunk = 64 * 1024;
  static const int _maxTitleLength = 200;

  final MyBooksLocalDataSource _local;
  final FileStore _files;
  final PdfInspector _inspector;

  int _sequence = 0;

  File _pdf(String name) =>
      _files.resolve(_files.relative(AppConfig.myBooksDirectory, name));

  File _cover(String name) =>
      _files.resolve(_files.relative(AppConfig.myCoversDirectory, name));

  @override
  Future<List<MyBook>> readAll() async => [
    for (final record in await _local.readAll())
      MyBook(
        id: record.id,
        title: record.title,
        filePath: _pdf(record.fileName).path,
        coverPath: switch (record.coverName) {
          final String name => _cover(name).path,
          null => null,
        },
        sizeBytes: record.sizeBytes,
        addedAt: record.addedAt,
        progress: record.progress,
        lastReadAt: record.lastReadAt,
      ),
  ];

  Future<void> _gate = Future<void>.value();

  Future<T> _exclusive<T>(Future<T> Function() action) {
    final run = _gate.then((_) => action());
    _gate = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  @override
  Future<ImportResult> importPdf(PickedPdf source) =>
      _exclusive(() => _importPdf(source));

  Future<ImportResult> _importPdf(PickedPdf source) async {
    final addedAt = DateTime.now();
    final stem = '${addedAt.microsecondsSinceEpoch}_${_sequence++}';
    final fileName = '$stem.pdf';
    final coverName = '$stem.png';
    final target = _pdf(fileName);
    final partial = File('${target.path}${AppConfig.partialSuffix}');
    final cover = _cover(coverName);
    var committed = false;

    try {
      await target.parent.create(recursive: true);
      await File(source.path).copy(partial.path);
      if (!await _hasPdfSignature(partial)) {
        return const ImportResult(ImportOutcome.invalid);
      }

      final size = await partial.length();
      if (await _findDuplicate(partial, size) case final existing?) {
        return ImportResult(
          ImportOutcome.duplicate,
          await _local.idOfFile(existing),
        );
      }

      await partial.rename(target.path);
      final image = await _inspector.inspect(target.path);
      final savedCover = image == null ? false : await _saveCover(cover, image);

      final id = await _local.insert(
        title: titleFromFileName(source.name),
        fileName: fileName,
        coverName: savedCover ? coverName : null,
        sizeBytes: size,
        addedAt: addedAt,
      );
      committed = true;
      return ImportResult(ImportOutcome.imported, id);
    } on PasswordProtectedException {
      return const ImportResult(ImportOutcome.passwordProtected);
    } on InvalidDocumentException {
      return const ImportResult(ImportOutcome.invalid);
    } on Exception catch (error, stackTrace) {
      _report(error, stackTrace);
      return const ImportResult(ImportOutcome.failed);
    } finally {
      await _deleteQuietly(partial);
      if (!committed) {
        await _deleteQuietly(target);
        await _deleteQuietly(cover);
      }
    }
  }

  Future<String?> _findDuplicate(File candidate, int size) async {
    for (final name in await _local.fileNamesOfSize(size)) {
      final existing = _pdf(name);
      if (await existing.exists() &&
          await _sameContent(candidate, existing, size)) {
        return name;
      }
    }
    return null;
  }

  @override
  Future<void> rename(int id, String title) async {
    final clean = _cleanTitle(title);
    if (clean.isNotEmpty) await _local.rename(id, clean);
  }

  @override
  Future<void> delete(int id) => _exclusive(() async {
    final record = await _local.find(id);
    if (record == null) return;
    await _local.delete(id);
    await _deleteQuietly(_pdf(record.fileName));
    if (record.coverName case final name?) await _deleteQuietly(_cover(name));
  });

  @override
  Future<void> reconcile() => _exclusive(() async {
    final files = <String>{};
    final covers = <String>{};
    for (final record in await _local.readAll()) {
      if (await _pdf(record.fileName).exists()) {
        files.add(record.fileName);
        if (record.coverName case final name?) covers.add(name);
      } else {
        await _local.delete(record.id);
      }
    }
    await _sweep(AppConfig.myBooksDirectory, keep: files);
    await _sweep(AppConfig.myCoversDirectory, keep: covers);
  });

  @visibleForTesting
  static String titleFromFileName(String fileName) {
    final stem = p.basenameWithoutExtension(fileName).replaceAll('_', ' ');
    final title = _cleanTitle(stem);
    return title.isEmpty ? AppStrings.untitled : title;
  }

  static String _cleanTitle(String value) {
    final collapsed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return String.fromCharCodes(collapsed.runes.take(_maxTitleLength));
  }

  Future<bool> _hasPdfSignature(File file) async {
    final handle = await file.open();
    try {
      final header = await handle.read(_headerLength);
      return latin1.decode(header).contains(_pdfSignature);
    } finally {
      await handle.close();
    }
  }

  Future<bool> _sameContent(File a, File b, int size) async {
    if (await b.length() != size) return false;
    final first = await a.open();
    try {
      final second = await b.open();
      try {
        for (var offset = 0; offset < size; offset += _compareChunk) {
          final length = math.min(_compareChunk, size - offset);
          if (!listEquals(
            await first.read(length),
            await second.read(length),
          )) {
            return false;
          }
        }
        return true;
      } finally {
        await second.close();
      }
    } finally {
      await first.close();
    }
  }

  Future<bool> _saveCover(File file, Uint8List bytes) async {
    try {
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
      return true;
    } on FileSystemException catch (error, stackTrace) {
      _report(error, stackTrace);
      return false;
    }
  }

  Future<void> _sweep(String directory, {required Set<String> keep}) async {
    final folder = _files.directory(directory);
    if (!await folder.exists()) return;
    await for (final entity in folder.list()) {
      if (entity is File && !keep.contains(p.basename(entity.path))) {
        await _deleteQuietly(entity);
      }
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException catch (error, stackTrace) {
      _report(error, stackTrace);
    }
  }

  void _report(Object error, StackTrace stackTrace) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stackTrace),
  );
}
