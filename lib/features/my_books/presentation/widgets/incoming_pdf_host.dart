import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/error_messages.dart';
import '../../../catalog/presentation/providers/download_controller.dart';
import '../../domain/entities/my_book.dart';
import '../../domain/entities/pdf_import.dart';
import '../import_summary.dart';
import '../open_my_book.dart';
import '../providers/import_controller.dart';
import '../providers/my_books_controller.dart';
import '../screens/my_books_screen.dart';

/// Imports PDFs that other apps open or share with PDFly, then shows them.
class IncomingPdfHost extends ConsumerStatefulWidget {
  const IncomingPdfHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<IncomingPdfHost> createState() => _IncomingPdfHostState();
}

class _IncomingPdfHostState extends ConsumerState<IncomingPdfHost> {
  StreamSubscription<List<PickedPdf>>? _subscription;
  Future<void> _queue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    final source = ref.read(incomingPdfSourceProvider);
    _subscription = source.onNew.listen(_enqueue);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initial = await source.takeInitial();
      if (initial.isNotEmpty) _enqueue(initial);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _enqueue(List<PickedPdf> files) {
    _queue = _queue.then((_) => _handle(files));
  }

  Future<void> _handle(List<PickedPdf> files) async {
    if (!mounted) return;
    final source = ref.read(incomingPdfSourceProvider);
    try {
      final batch = await ref
          .read(importControllerProvider.notifier)
          .importIncoming(files);
      if (mounted) await _present(batch);
    } on Exception catch (error) {
      _show(describeError(error));
    } finally {
      await source.release(files);
    }
  }

  Future<void> _present(ImportBatch batch) async {
    final ids = batch.bookIds;
    // Popping routes while a download sheet is up would unbalance its pop.
    final downloading = ref.read(downloadControllerProvider) != null;
    if (ids.isEmpty || downloading) {
      _show(describeImport(batch.summary));
      return;
    }

    final library = ref.read(myBooksControllerProvider.notifier);
    await library.reload();
    if (!mounted) return;
    final books = ref.read(myBooksControllerProvider).value ?? const <MyBook>[];

    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    if (ids.length == 1) {
      final book = books.where((b) => b.id == ids.single).firstOrNull;
      if (book != null) {
        unawaited(navigator.push(myBookReaderRoute(ref, book)));
        return;
      }
    } else {
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const MyBooksScreen()),
        ),
      );
    }
    _show(describeImport(batch.summary));
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
