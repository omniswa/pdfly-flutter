import 'package:path/path.dart' as p;

/// Cache file name for a book's cover. A new version gets a new name.
String coverFileName({
  required int id,
  required int version,
  required String coverPath,
}) => '${id}_v${version}_${p.basename(coverPath)}';
