import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const Color _accent = Color(0xFFA4502F);
  static const Color _paper = Color(0xFFFAF7F2);
  static const Color _ink = Color(0xFF121212);

  static const Color readerCanvas = Color(0xFFEDEDED);

  static const Color scrim = Color(0xE6000000);
  static const Color onScrim = Colors.white;

  static final ThemeData light = _build(Brightness.light, _paper);
  static final ThemeData dark = _build(Brightness.dark, _ink);

  static const Color readerCanvasNight = Color(0xFF0E0E0E);
  static const Color nightPageTint = Color(0xFFE6E6E6);

  static ThemeData _build(Brightness brightness, Color surface) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: brightness,
    ).copyWith(surface: surface);
    final base = ThemeData(colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: surface,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleSmall: base.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          height: 1.2,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.fixed),
    );
  }
}
