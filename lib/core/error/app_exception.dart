/// Domain-level failures. Data sources translate platform errors into these so
/// the UI never has to know about HTTP, SQLite or the file system.
sealed class AppException implements Exception {
  const AppException([this.cause]);

  final Object? cause;

  @override
  String toString() => '$runtimeType($cause)';
}

final class NetworkException extends AppException {
  const NetworkException([super.cause]);
}

final class ServerException extends AppException {
  const ServerException([super.cause]);
}

final class DataFormatException extends AppException {
  const DataFormatException([super.cause]);
}

final class StorageException extends AppException {
  const StorageException([super.cause]);
}

final class InvalidDocumentException extends AppException {
  const InvalidDocumentException([super.cause]);
}
