abstract final class ProgressCalculator {
  static double calculate({
    required int page,
    required int totalPages,
    required double pageFraction,
    required bool atEnd,
  }) {
    if (totalPages <= 0) return 0;
    if (atEnd) return 1;
    return ((page - 1 + pageFraction.clamp(0.0, 1.0)) / totalPages).clamp(
      0.0,
      1.0,
    );
  }
}
