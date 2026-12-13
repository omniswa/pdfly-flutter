import 'package:sqflite/sqflite.dart';

import '../../core/error/app_exception.dart';

Future<T> guardDb<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DatabaseException catch (error) {
    throw StorageException(error);
  }
}
