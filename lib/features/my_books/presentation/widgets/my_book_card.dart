import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/book_tile.dart';
import '../../domain/entities/my_book.dart';

class MyBookCard extends StatelessWidget {
  const MyBookCard({
    super.key,
    required this.book,
    required this.onTap,
    required this.onLongPress,
  });

  final MyBook book;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) => BookTile(
    coverPath: book.coverPath,
    title: book.title,
    subtitle: formatBytes(book.sizeBytes),
    caption: formatDate(book.addedAt),
    progress: book.progress,
    semanticsLabel: AppStrings.myBookLabel(
      book.title,
      formatDate(book.addedAt),
    ),
    onTap: onTap,
    onLongPress: onLongPress,
  );
}
