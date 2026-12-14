import '../../../core/constants/app_strings.dart';
import '../domain/entities/pdf_import.dart';
import 'providers/import_controller.dart';

String describeImport(ImportSummary summary) => [
  for (final outcome in ImportOutcome.values)
    if (summary[outcome] case final count?)
      switch (outcome) {
        ImportOutcome.imported => AppStrings.importedCount(count),
        ImportOutcome.duplicate => AppStrings.duplicateCount(count),
        ImportOutcome.invalid => AppStrings.invalidCount(count),
        ImportOutcome.passwordProtected => AppStrings.protectedCount(count),
        ImportOutcome.failed => AppStrings.failedCount(count),
      },
].join(' · ');
