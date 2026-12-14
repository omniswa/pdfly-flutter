import 'package:material_ui/material_ui.dart';

import '../screens/reading_stats_screen.dart';
import '../stats_strings.dart';

class ReadingStatsDrawerTile extends StatelessWidget {
  const ReadingStatsDrawerTile({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.insights_outlined),
    title: const Text(StatsStrings.title),
    onTap: () {
      final navigator = Navigator.of(context)..pop();
      ReadingStatsScreen.open(navigator);
    },
  );
}
