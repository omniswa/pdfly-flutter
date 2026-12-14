import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/my_book.dart';

final myBooksControllerProvider =
    AsyncNotifierProvider<MyBooksController, List<MyBook>>(
      MyBooksController.new,
    );

class MyBooksController extends AsyncNotifier<List<MyBook>> {
  @override
  Future<List<MyBook>> build() async {
    final repository = ref.watch(myBooksRepositoryProvider);
    try {
      await repository.reconcile();
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
    return repository.readAll();
  }

  Future<void> reload() async {
    final books = await ref.read(myBooksRepositoryProvider).readAll();
    if (ref.mounted) state = AsyncData(books);
  }

  Future<void> rename(int id, String title) async {
    await ref.read(myBooksRepositoryProvider).rename(id, title);
    await reload();
  }

  Future<void> delete(int id) async {
    try {
      await ref.read(myBooksRepositoryProvider).delete(id);
    } finally {
      await reload();
    }
  }
}
