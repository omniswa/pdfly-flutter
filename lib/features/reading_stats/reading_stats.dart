/// Everything the rest of the app uses from the Reading Stats feature.
///
/// To remove it: delete this folder and its tests, then undo the one use of
/// each export below (main.dart, app.dart, the catalog drawer). The reader's
/// activity hook does nothing without an override and can stay.
library;

export 'presentation/providers/reading_stats_providers.dart'
    show readingStatsOverrides;
export 'presentation/widgets/goal_celebration_host.dart';
export 'presentation/widgets/reading_stats_drawer_tile.dart';
