import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import 'catalog_controller.dart';

typedef StorageSummary = ({int count, int bytes});

final storageSummaryProvider = FutureProvider.autoDispose<StorageSummary>((
  ref,
) async {
  final books = ref.watch(catalogControllerProvider).value?.books ?? const [];
  final files = ref.watch(bookFileRepositoryProvider);
  var count = 0;
  var bytes = 0;
  for (final item in books) {
    final record = item.download;
    if (record == null) continue;
    final size = await files.sizeOf(record);
    if (size == 0) continue;
    count++;
    bytes += size;
  }
  return (count: count, bytes: bytes);
});
