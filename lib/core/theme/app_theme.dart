import 'package:material_ui/material_ui.dart';

/// "Ink and paper": warm neutrals with a terracotta accent.
abstract final class AppTheme {
  static const Color _accent = Color(0xFFA4502F);
  static const Color _paper = Color(0xFFFAF7F2);
  static const Color _ink = Color(0xFF121212);

  /// Surround of PDF pages. Night mode inverts it to near-black.
  static const Color readerCanvas = Color(0xFFEDEDED);

  static const Color scrim = Color(0xE6000000);
  static const Color onScrim = Colors.white;

  static final ThemeData light = _build(Brightness.light, _paper);
  static final ThemeData dark = _build(Brightness.dark, _ink);

  static ThemeData _build(Brightness brightness, Color surface) {
    final scheme = ColorScheme.fromSeed(seedColor: _accent, brightness: brightness)
        .copyWith(surface: surface);
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: surface,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600, height: 1.2),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
