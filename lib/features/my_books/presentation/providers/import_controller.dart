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

final importControllerProvider =
    NotifierProvider<ImportController, ImportProgress?>(ImportController.new);

class ImportController extends Notifier<ImportProgress?> {
  @override
  ImportProgress? build() => null;

  Future<ImportSummary?> importFromDevice() async {
    if (state != null) return null;
    state = const ImportProgress();
    final picker = ref.read(pdfPickerProvider);
    final repository = ref.read(myBooksRepositoryProvider);
    final library = ref.read(myBooksControllerProvider.notifier);
    final summary = <ImportOutcome, int>{};
    try {
      final files = await picker.pick();
      for (final (index, file) in files.indexed) {
        state = ImportProgress(index + 1, files.length);
        final outcome = await repository.importPdf(file);
        summary.update(outcome, (count) => count + 1, ifAbsent: () => 1);
        if (outcome == ImportOutcome.imported) await library.reload();
      }
      return summary;
    } finally {
      await picker.cleanUp();
      state = null;
    }
  }
}
