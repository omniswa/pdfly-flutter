import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/pdf_import.dart';
import 'my_books_controller.dart';

@immutable
class ImportProgress {
  const ImportProgress([this.current = 0, this.total = 0]);

  final int current;
  final int total;

  @override
  bool operator ==(Object other) =>
      other is ImportProgress &&
      other.current == current &&
      other.total == total;

  @override
  int get hashCode => Object.hash(current, total);
}

typedef ImportSummary = Map<ImportOutcome, int>;
typedef ImportBatch = ({ImportSummary summary, List<int> bookIds});

final importControllerProvider =
    NotifierProvider<ImportController, ImportProgress?>(ImportController.new);

class ImportController extends Notifier<ImportProgress?> {
  Future<void> _queue = Future<void>.value();

  @override
  ImportProgress? build() => null;

  Future<ImportSummary?> importFromDevice() async {
    if (state != null) return null;
    state = const ImportProgress();
    final picker = ref.read(pdfPickerProvider);
    try {
      final files = await picker.pick();
      return (await _import(files)).summary;
    } finally {
      await picker.cleanUp();
      state = null;
    }
  }

  /// For files handed in by other apps ("Open with", share).
  Future<ImportBatch> importIncoming(List<PickedPdf> files) =>
      _serialized(() async {
        state = const ImportProgress();
        try {
          return await _import(files);
        } finally {
          state = null;
        }
      });

  Future<T> _serialized<T>(Future<T> Function() job) {
    final run = _queue.then((_) => job());
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<ImportBatch> _import(List<PickedPdf> files) async {
    final repository = ref.read(myBooksRepositoryProvider);
    final library = ref.read(myBooksControllerProvider.notifier);
    final summary = <ImportOutcome, int>{};
    final ids = <int>[];
    for (final (index, file) in files.indexed) {
      state = ImportProgress(index + 1, files.length);
      final result = await repository.importPdf(file);
      summary.update(result.outcome, (c) => c + 1, ifAbsent: () => 1);
      if (result.bookId case final id?) ids.add(id);
      if (result.outcome == ImportOutcome.imported) await library.reload();
    }
    return (summary: summary, bookIds: ids);
  }
}
