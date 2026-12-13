import 'dart:ui';

import 'package:pdfrx/pdfrx.dart';

import '../../domain/entities/reader_preferences.dart';
import '../../domain/entities/reading_state.dart';
import '../../domain/services/progress_calculator.dart';

typedef ViewportSnapshot = ({
  ReadingPosition position,
  int totalPages,
  double progress,
});

abstract final class ViewportMapper {
  static const double _endTolerance = 1;

  static ViewportSnapshot? capture(
    PdfViewerController controller,
    ScrollMode mode,
  ) {
    if (!controller.isReady) return null;
    final page = controller.pageNumber;
    final pages = controller.layout.pageLayouts;
    if (page == null || page < 1 || page > pages.length) return null;

    final rect = pages[page - 1];
    if (rect.isEmpty) return null;
    final visible = controller.visibleRect;
    final paged = mode == ScrollMode.paged;

    final home = controller.coverScale;
    final relativeZoom = home > 0 ? controller.currentZoom / home : 1.0;

    return (
      position: ReadingPosition(
        page: page,
        anchorX: (visible.center.dx - rect.left) / rect.width,
        anchorY: (visible.center.dy - rect.top) / rect.height,
        zoom: relativeZoom,
      ),
      totalPages: pages.length,
      progress: ProgressCalculator.calculate(
        page: page,
        totalPages: pages.length,
        pageFraction: paged ? 1 : (visible.bottom - rect.top) / rect.height,
        atEnd:
            !paged &&
            visible.bottom >= controller.documentSize.height - _endTolerance,
      ),
    );
  }

  static Future<void> restore(
    PdfViewerController controller,
    ReadingPosition position,
  ) async {
    final pages = controller.layout.pageLayouts;
    if (pages.isEmpty) return;
    final rect = pages[position.page.clamp(1, pages.length) - 1];
    final center = Offset(
      rect.left + position.anchorX * rect.width,
      rect.top + position.anchorY * rect.height,
    );
    final home = controller.coverScale;
    final absoluteZoom = home > 0
        ? position.zoom * home
        : controller.currentZoom;
    final zoom = absoluteZoom.clamp(controller.minScale, controller.maxScale);
    await controller.goTo(
      controller.calcMatrixFor(center, zoom: zoom),
      duration: Duration.zero,
    );
  }
}
