import 'package:material_ui/material_ui.dart';
import 'package:pdfly/features/my_books/presentation/widgets/incoming_pdf_host.dart';

import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'features/catalog/presentation/screens/catalog_screen.dart';
import 'features/reading_stats/reading_stats.dart';

class PdflyApp extends StatelessWidget {
  const PdflyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppStrings.appTitle,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: const GoalCelebrationHost(
      child: IncomingPdfHost(child: CatalogScreen()),
    ),
  );
}
