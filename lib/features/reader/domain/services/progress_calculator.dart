/// Pure reading-progress rules.
abstract final class ProgressCalculator {
  /// [pageFraction] is how much of the current page has scrolled into view.
  static double calculate({
    required int page,
    required int totalPages,
    required double pageFraction,
    required bool atEnd,
  }) {
    if (totalPages <= 0) return 0;
    if (atEnd) return 1;
    return ((page - 1 + pageFraction.clamp(0.0, 1.0)) / totalPages).clamp(0.0, 1.0);
  }
}
