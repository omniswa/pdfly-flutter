import 'dart:io';

import 'package:path/path.dart' as p;

/// Resolves paths under the application documents directory. Only relative
/// paths are persisted, so records survive if the sandbox root changes.
class FileStore {
  const FileStore(this.rootPath);

  final String rootPath;

  File resolve(String relativePath) => File(p.join(rootPath, relativePath));

  String relative(String directory, String fileName) => p.join(directory, fileName);

  Future<void> delete(String relativePath) async {
    final file = resolve(relativePath);
    if (await file.exists()) await file.delete();
  }
}
