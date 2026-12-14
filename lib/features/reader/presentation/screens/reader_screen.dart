import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/constants/app_config.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/error/error_messages.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/reader_preferences.dart';
import '../../domain/entities/reading_state.dart';
import '../../domain/repositories/reader_repositories.dart';
import '../../domain/services/reading_activity_listener.dart';
import '../controllers/reading_session.dart';
import '../controllers/viewport_mapper.dart';
import '../providers/preferences_controller.dart';
import '../providers/reading_activity_provider.dart';
import '../widgets/reader_bars.dart';
import '../widgets/toc_sheet.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({
    super.key,
    required this.bookId,
    required this.activityKey,
    required this.title,
    required this.filePath,
    required this.readingStates,
    required this.onClosed,
    required this.onDiscard,
    required this.discardLabel,
  });

  final int bookId;

  /// Identifies this book across libraries for activity listeners.
  final String activityKey;
  final String title;
  final String filePath;

  /// Where progress is kept. Each library has its own store.
  final ReadingStateRepository readingStates;

  /// Called after the final progress save.
  final Future<void> Function() onClosed;

  /// Removes a file that cannot be opened.
  final Future<void> Function() onDiscard;
  final String discardLabel;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  final PdfViewerController _controller = PdfViewerController();
  final ValueNotifier<PageStatus?> _status = ValueNotifier(null);
  final ValueNotifier<bool> _chrome = ValueNotifier(true);
  final ValueNotifier<List<TocEntry>> _outline = ValueNotifier(const []);

  late final ReadingSession _session;
  late final AppLifecycleListener _lifecycle;
  late final Future<ReadingState?> _savedState;

  ReadingPosition? _initialPosition;
  ReadingPosition? _position;
  double _initialProgress = 0;
  ReadingActivitySession? _activity;
  bool _viewerReady = false;

  bool _restoring = true;
  int _restoreGeneration = 0;

  Timer? _captureTimer;
  DateTime _lastCapture = DateTime.fromMillisecondsSinceEpoch(0);

  ui.Size? _lastViewSize;

  ReaderPreferences? _cachedPrefs;
  PdfViewerParams? _cachedParams;

  ScrollMode get _mode =>
      ref.read(preferencesControllerProvider).value?.scrollMode ??
      ScrollMode.continuous;

  @override
  void initState() {
    super.initState();
    _session = ReadingSession(widget.readingStates, onClosed: widget.onClosed);
    _savedState = _loadSavedState();
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        _captureTimer?.cancel();
        _captureTimer = null;
        _capture();
        unawaited(_session.flush());
        _activity?.pause();
      },
      onResume: () => _activity?.resume(),
    );
    _controller.addListener(_scheduleCapture);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _captureTimer?.cancel();
    _controller.removeListener(_scheduleCapture);
    _lifecycle.dispose();
    unawaited(_session.close());
    _activity?.close();
    _status.dispose();
    _chrome.dispose();
    _outline.dispose();
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted || !_viewerReady) return;
    final size = View.of(context).physicalSize;
    final changed = _lastViewSize != null && size != _lastViewSize;
    _lastViewSize = size;
    final position = _position;
    if (!changed || position == null) return;
    unawaited(
      _afterLayout(() => ViewportMapper.restore(_controller, position)),
    );
  }

  Future<ReadingState?> _loadSavedState() async {
    try {
      final state = await widget.readingStates.find(widget.bookId);
      _initialPosition = state?.position;
      _initialProgress = state?.progress ?? 0;
      return state;
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      return null;
    }
  }

  void _scheduleCapture() {
    if (_captureTimer != null) return;
    final wait =
        ReaderConfig.captureThrottle - DateTime.now().difference(_lastCapture);
    if (wait <= Duration.zero) {
      _capture();
      return;
    }
    _captureTimer = Timer(wait, () {
      _captureTimer = null;
      _capture();
    });
  }

  void _capture() {
    if (!mounted || !_viewerReady || _restoring) return;
    _lastCapture = DateTime.now();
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
    _activity?.pageShown(
      page: snapshot.position.page,
      progress: snapshot.progress,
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
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(ReaderConfig.relayoutSettle);
      if (!mounted ||
          generation != _restoreGeneration ||
          !_controller.isReady) {
        return;
      }
      await apply();
    } catch (e, s) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s));
    } finally {
      if (mounted && generation == _restoreGeneration) {
        _restoring = false;
        _capture();
      }
    }
  }

  Future<void> _onViewerReady(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    _viewerReady = true;
    _activity ??= ref
        .read(readingActivityListenerProvider)
        .open(
          bookKey: widget.activityKey,
          title: widget.title,
          initialProgress: _initialProgress,
        );
    _lastViewSize = View.of(context).physicalSize;
    final saved = _initialPosition;
    unawaited(
      _afterLayout(() async {
        if (saved != null) await ViewportMapper.restore(_controller, saved);
      }),
    );
    try {
      final outline = flattenOutline(await document.loadOutline());
      if (mounted) _outline.value = outline;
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
    final themeChanged = before.theme != after.theme;
    if (!_viewerReady || (!modeChanged && !spacingChanged && !themeChanged)) {
      return;
    }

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
    if (_chrome.value == visible) return;
    _chrome.value = visible;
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
        _setChrome(!_chrome.value);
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
      builder: (_) => TocSheet(
        entries: _outline.value,
        currentPage: _status.value?.page ?? 1,
      ),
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
      await widget.onDiscard();
      if (mounted) Navigator.pop<bool>(context, true);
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
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            AppStrings.openFailed,
            style: TextStyle(color: scheme.onSurface),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _discardBrokenFile,
            child: Text(widget.discardLabel),
          ),
        ],
      ),
    );
  }

  PdfViewerParams _paramsFor(ReaderPreferences preferences) {
    if (_cachedPrefs == preferences && _cachedParams != null) {
      return _cachedParams!;
    }
    _cachedPrefs = preferences;
    return _cachedParams = _buildParams(preferences);
  }

  PdfViewerParams _buildParams(ReaderPreferences preferences) {
    final paged = preferences.scrollMode == ScrollMode.paged;
    final night = preferences.theme == ReadingTheme.night;
    return PdfViewerParams(
      zoomStepsDelegateProvider: const PdfViewerZoomStepsDelegateProviderSmart(
        zoomStep: 1.4,
      ),
      backgroundColor: night
          ? AppTheme.readerCanvasNight
          : AppTheme.readerCanvas,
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
      darkMode: night ? const PdfDarkModeSettings() : null,
      textSelectionParams: const PdfTextSelectionParams(enabled: false),
      onViewerReady: _onViewerReady,
      onPageChanged: (_) => _scheduleCapture(),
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
                    child: Listener(
                      onPointerDown: (_) => _activity?.interaction(),
                      child: PdfViewer.file(
                        widget.filePath,
                        controller: _controller,
                        useProgressiveLoading: false,
                        initialPageNumber: saved.data?.position.page ?? 1,
                        params: _paramsFor(preferences),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _chrome,
                    builder: (_, visible, _) => AutoHideBar(
                      visible: visible,
                      alignment: Alignment.topCenter,
                      child: ValueListenableBuilder<List<TocEntry>>(
                        valueListenable: _outline,
                        builder: (_, outline, _) => ReaderTopBar(
                          title: widget.title,
                          onContents: outline.isEmpty ? null : _showContents,
                        ),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _chrome,
                    builder: (_, visible, _) => AutoHideBar(
                      visible: visible,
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
