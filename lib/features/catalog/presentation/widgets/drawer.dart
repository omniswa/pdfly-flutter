import 'package:material_ui/material_ui.dart';

class CatalogDrawer extends StatelessWidget {
  const CatalogDrawer({super.key});

  @override
  Widget build(BuildContext context) =>
      const Drawer(child: SafeArea(child: SizedBox.shrink()));
}
