import '../entities/my_book.dart';
import '../entities/pdf_import.dart';

abstract interface class MyBooksRepository {
  Future<void> reconcile();

  Future<List<MyBook>> readAll();

  Future<ImportOutcome> importPdf(PickedPdf source);

  Future<void> rename(int id, String title);

  Future<void> delete(int id);
}
