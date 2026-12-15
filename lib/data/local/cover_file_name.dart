import 'package:path/path.dart' as p;

String coverFileName({
  required int id,
  required int version,
  required String coverPath,
}) => '${id}_v${version}_${p.basename(coverPath)}';
