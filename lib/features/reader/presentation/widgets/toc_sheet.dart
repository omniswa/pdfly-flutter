import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/constants/app_strings.dart';

typedef TocEntry = ({String title, int depth, PdfDest? dest});

List<TocEntry> flattenOutline(List<PdfOutlineNode> nodes, [int depth = 0]) => [
  for (final node in nodes) ...[
    (title: node.title.trim(), depth: depth, dest: node.dest),
    ...flattenOutline(node.children, depth + 1),
  ],
];

class TocSheet extends StatelessWidget {
  const TocSheet({super.key, required this.entries, required this.currentPage});

  final List<TocEntry> entries;
  final int currentPage;

  static const int _maxIndentLevel = 4;

  @override
  Widget build(BuildContext context) {
    final current = entries.lastIndexWhere(
      (entry) => entry.dest != null && entry.dest!.pageNumber <= currentPage,
    );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, scroll) => Column(
        children: [
          Text(
            AppStrings.contents,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return ListTile(
                  enabled: entry.dest != null,
                  selected: index == current,
                  contentPadding: EdgeInsets.only(
                    left: 24.0 + 16 * entry.depth.clamp(0, _maxIndentLevel),
                    right: 24,
                  ),
                  title: Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: entry.dest == null
                      ? null
                      : Text('${entry.dest!.pageNumber}'),
                  onTap: () => Navigator.pop(context, entry.dest),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
