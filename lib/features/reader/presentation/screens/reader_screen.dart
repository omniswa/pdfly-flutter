import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/error/error_messages.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../catalog/presentation/providers/catalog_controller.dart';
import '../../../catalog/presentation/providers/download_controller.dart';
import '../../domain/entities/reader_preferences.dart';
import '../../domain/entities/reading_state.dart';
import '../controllers/reading_session.dart';
import '../controllers/viewport_mapper.dart';
import '../providers/preferences_controller.dart';
import '../widgets/reader_bars.dart';
import '../widgets/toc_sheet.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.bookId,
    required this.title,
    required this.filePath,
  });

  final int bookId;
  final String title;
  final String filePath;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  static const ColorFilter _identity = ColorFilter.matrix(<double>[
    1,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ]);
  static const ColorFilter _invert = ColorFilter.matrix(<double>[
    -1,
    0,
    0,
    0,
    255,
    0,
    -1,
    0,
    0,
    255,
    0,
    0,
    -1,
    0,
    255,
    0,
    0,
    0,
    1,
    0,
  ]);

  final PdfViewerController _controller = PdfViewerController();
  final ValueNotifier<PageStatus?> _status = ValueNotifier(null);

  late final ReadingSession _session;
  late final AppLifecycleListener _lifecycle;
  late final Future<ReadingState?> _savedState;

  ReadingPosition? _initialPosition;
  ReadingPosition? _position;
  ScrollMode _mode = ScrollMode.continuous;
  List<TocEntry> _outline = const [];
  bool _chromeVisible = true;
  bool _viewerReady = false;

  bool _restoring = true;
  int _restoreGeneration = 0;

  @override
  void initState() {
    super.initState();
    final repository = ref.read(readingStateRepositoryProvider);
    final catalog = ref.read(catalogControllerProvider.notifier);
    _session = ReadingSession(repository, onClosed: catalog.reloadFromCache);
    _savedState = _loadSavedState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => unawaited(_session.flush()),
    );
    _controller.addListener(_capture);
  }

  @override
  void dispose() {
    _controller.removeListener(_capture);
    _lifecycle.dispose();
    unawaited(_session.close());
    _status.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  Future<ReadingState?> _loadSavedState() async {
    try {
      final state = await ref
          .read(readingStateRepositoryProvider)
          .find(widget.bookId);
      _initialPosition = state?.position;
      return state;
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return null;
    }
  }

  void _capture() {
    if (!mounted || !_viewerReady || _restoring) return;
    final snapshot = ViewportMapper.capture(_controller, _mode);
    if (snapshot == null) return;
    _position = snapshot.position;
    _session.record(
      ReadingState(
        bookId: widget.bookId,
        position: snapshot.position,
        totalPages: snapshot.totalPages,
        progress: snapshot.progress,
        lastReadAt: DateTime.now(),
      ),
    );
    _publish(
      PageStatus(
        page: snapshot.position.page,
        totalPages: snapshot.totalPages,
        progress: snapshot.progress,
      ),
    );
  }

  void _publish(PageStatus status) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _status.value = status;
      });
    } else {
      _status.value = status;
    }
  }

  Future<void> _afterLayout(Future<void> Function() apply) async {
    final generation = ++_restoreGeneration;
    _restoring = true;
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(ReaderConfig.relayoutSettle);
    if (!mounted || generation != _restoreGeneration || !_controller.isReady) {
      return;
    }
    await apply();
    if (!mounted || generation != _restoreGeneration) return;
    _restoring = false;
    _capture();
  }

  Future<void> _onViewerReady(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    _viewerReady = true;
    final saved = _initialPosition;
    unawaited(
      _afterLayout(() async {
        if (saved != null) await ViewportMapper.restore(_controller, saved);
      }),
    );
    try {
      final outline = flattenOutline(await document.loadOutline());
      if (mounted) setState(() => _outline = outline);
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }

  void _onPreferencesChanged(
    AsyncValue<ReaderPreferences>? previous,
    AsyncValue<ReaderPreferences> next,
  ) {
    final before = previous?.value;
    final after = next.value;
    if (before == null || after == null) return;
    final modeChanged = before.scrollMode != after.scrollMode;
    final spacingChanged = before.pageSpacing != after.pageSpacing;
    _mode = after.scrollMode;
    if (!_viewerReady || (!modeChanged && !spacingChanged)) return;

    final position = _position;
    if (position == null) return;
    unawaited(
      _afterLayout(() async {
        if (modeChanged) {
          await _controller.goToPage(
            pageNumber: position.page,
            duration: Duration.zero,
          );
        } else {
          await ViewportMapper.restore(_controller, position);
        }
      }),
    );
  }

  void _setChrome(bool visible) {
    if (_chromeVisible == visible) return;
    setState(() => _chromeVisible = visible);
    unawaited(
      SystemChrome.setEnabledSystemUIMode(
        visible ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
      ),
    );
  }

  bool _onTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    switch (details.type) {
      case PdfViewerGeneralTapType.tap:
        _setChrome(!_chromeVisible);
        return true;
      case PdfViewerGeneralTapType.doubleTap:
        _toggleZoom(controller, details.localPosition);
        return true;
      default:
        return false;
    }
  }

  void _toggleZoom(PdfViewerController controller, Offset localPosition) {
    final currentZoom = controller.currentZoom;
    final homeZoom = controller.coverScale;
    final targetZoom = currentZoom > homeZoom + 0.01
        ? homeZoom
        : controller.getNextZoom(loop: false);
    if ((targetZoom - currentZoom).abs() < 0.01) return;

    unawaited(
      controller.zoomOnLocalPosition(
        localPosition: localPosition,
        newZoom: targetZoom,
      ),
    );
  }

  Future<void> _showContents() async {
    final dest = await showModalBottomSheet<PdfDest>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          TocSheet(entries: _outline, currentPage: _status.value?.page ?? 1),
    );
    if (dest == null || !mounted || !_controller.isReady) return;
    _setChrome(false);
    await _controller.goToDest(dest, duration: ReaderConfig.jumpAnimation);
  }

  void _jumpTo(int page) {
    if (!_controller.isReady) return;
    unawaited(
      _controller.goToPage(
        pageNumber: page,
        duration: ReaderConfig.jumpAnimation,
      ),
    );
  }

  Future<void> _discardBrokenFile() async {
    try {
      await ref.read(downloadControllerProvider.notifier).remove(widget.bookId);
      if (mounted) Navigator.pop(context);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(describeError(error))));
    }
  }

  Widget _errorBanner(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
    PdfDocumentRef documentRef,
  ) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, size: 48, color: Colors.black54),
        const SizedBox(height: 12),
        const Text(
          AppStrings.openFailed,
          style: TextStyle(color: Colors.black87),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _discardBrokenFile,
          child: const Text(AppStrings.redownload),
        ),
      ],
    ),
  );

  PdfViewerParams _params(ReaderPreferences preferences) {
    final paged = preferences.scrollMode == ScrollMode.paged;
    return PdfViewerParams(
      zoomStepsDelegateProvider: const PdfViewerZoomStepsDelegateProviderSmart(
        zoomStep: 1.24,
      ),
      backgroundColor: AppTheme.readerCanvas,
      layoutStrategy: paged
          ? const SequentialPagesLayout(
              scrollDirection: Axis.horizontal,
              fitMode: PdfFitMode.fit,
              margin: ReaderConfig.pagedMargin,
              spacing: ReaderConfig.pagedMargin,
            )
          : SequentialPagesLayout(
              fitMode: PdfFitMode.fill,
              margin: 0,
              spacing: preferences.pageSpacing,
            ),
      paging: paged ? const PdfPaging() : null,
      pageAnchor: paged ? PdfPageAnchor.center : PdfPageAnchor.top,
      pageDropShadow: null,
      textSelectionParams: const PdfTextSelectionParams(enabled: false),
      calculateInitialPageNumber: (_, _) => _initialPosition?.page,
      onViewerReady: _onViewerReady,
      onPageChanged: (_) => _capture(),
      onInteractionStart: (_) => _setChrome(false),
      onGeneralTap: _onTap,
      errorBannerBuilder: _errorBanner,
      loadingBannerBuilder: (_, _, _) =>
          const Center(child: CircularProgressIndicator()),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(preferencesControllerProvider, _onPreferencesChanged);
    final preferences = ref.watch(preferencesControllerProvider).value;

    return FutureBuilder<ReadingState?>(
      future: _savedState,
      builder: (context, saved) {
        if (preferences == null ||
            saved.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        _mode = preferences.scrollMode;
        final night = preferences.theme == ReadingTheme.night;
        final controls = ref.read(preferencesControllerProvider.notifier);

        return Theme(
          data: night ? AppTheme.dark : AppTheme.light,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: night
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: night ? Brightness.dark : Brightness.light,
            ),
            child: Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: ColorFiltered(
                      colorFilter: night ? _invert : _identity,
                      child: PdfViewer.file(
                        widget.filePath,
                        controller: _controller,
                        useProgressiveLoading: false,
                        initialPageNumber: saved.data?.position.page ?? 1,
                        params: _params(preferences),
                      ),
                    ),
                  ),
                  AutoHideBar(
                    visible: _chromeVisible,
                    alignment: Alignment.topCenter,
                    child: ReaderTopBar(
                      title: widget.title,
                      onContents: _outline.isEmpty ? null : _showContents,
                    ),
                  ),
                  AutoHideBar(
                    visible: _chromeVisible,
                    alignment: Alignment.bottomCenter,
                    child: ReaderBottomBar(
                      status: _status,
                      preferences: preferences,
                      onJump: _jumpTo,
                      onToggleTheme: controls.toggleTheme,
                      onToggleScrollMode: controls.toggleScrollMode,
                      onSpacingChanged: (value) =>
                          controls.setSpacing(value, persist: false),
                      onSpacingChangeEnd: (value) =>
                          controls.setSpacing(value, persist: true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
