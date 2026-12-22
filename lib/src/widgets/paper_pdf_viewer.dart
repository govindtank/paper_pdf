import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../controller/paper_pdf_controller.dart';
import '../core/pdf_config.dart';
import '../core/pdf_exceptions.dart';
import '../core/pdf_source.dart';
import '../core/pdf_theme.dart';
import '../core/pdf_types.dart';
import '../engine/pdf_document_adapter.dart';
import '../engine/pdf_page_cache.dart';
import '../engine/pdf_page_models.dart';
import '../engine/pdfrx_adapter.dart';
import '../engine/render_scheduler.dart';
import '../layout/spread_calculator.dart';
import '../transitions/book_flip_3d_painter.dart';
import '../transitions/curl_geometry.dart';
import '../transitions/page_curl_painter.dart';
import '../transitions/pdf_book_chrome.dart';
import '../utils/keyboard_shortcuts.dart';
import 'built_in_ui/default_toolbar.dart';
import 'built_in_ui/outline_drawer.dart';
import 'built_in_ui/search_bar_overlay.dart';
import 'built_in_ui/settings_sheet.dart';
import 'built_in_ui/state_views.dart';
import 'built_in_ui/thumbnail_strip.dart';
import 'continuous_scroll_view.dart';
import 'pdf_page_surface.dart';

/// Builder callback for custom loading UI.
typedef PaperPdfLoadingBuilder =
    Widget Function(BuildContext context, PaperPdfLoadProgress? progress);

/// Builder callback for custom error UI.
typedef PaperPdfErrorBuilder =
    Widget Function(
      BuildContext context,
      PaperPdfException error,
      VoidCallback retry,
    );

/// Builder callback for custom encrypted-PDF password prompt UI.
typedef PaperPdfPasswordBuilder =
    Widget Function(
      BuildContext context,
      bool isWrongPassword,
      ValueChanged<String> submitPassword,
    );

/// Builder callback for custom chrome bars (headless mode).
typedef PaperPdfChromeBuilder =
    Widget Function(BuildContext context, PaperPdfController controller);

/// Builder callback for stacking custom widgets on top of each rendered page.
typedef PaperPdfPageOverlayBuilder =
    Widget Function(BuildContext context, int pageNumber, Size pageSize);

/// A production-grade, highly customizable Flutter PDF viewer featuring
/// interactive physics-based page curls, 3D spine book flips, slide/fade/scroll
/// modes, adaptive spreads, LTR/RTL reading direction, search, outline,
/// bookmarks, and ref-counted memory safety.
class PaperPdfViewer extends StatefulWidget {
  /// Creates a [PaperPdfViewer] from any [PaperPdfSource].
  const PaperPdfViewer({
    super.key,
    required this.source,
    this.controller,
    this.initialPage = 1,
    this.doubleSpreadBreakpoint = 720.0,
    this.theme = const PaperPdfTheme(),
    this.cacheConfig = const PaperPdfCacheConfig(),
    this.gestureConfig = const PaperPdfGestureConfig(),
    this.toolbarConfig = const PaperPdfToolbarConfig(),
    this.showDefaultControls = true,
    this.transitionBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.passwordBuilder,
    this.toolbarBuilder,
    this.bottomBarBuilder,
    this.pageOverlayBuilder,
    this.backgroundBuilder,
    this.onDocumentLoaded,
    this.onPageChanged,
    this.onError,
    this.onLinkTap,
    this.onCornerGrab,
    this.onFlipStart,
    this.onFlipComplete,
    this.onFlipCancel,
    this.onZoomChanged,
    this.onFullscreenChanged,
  });

  /// Convenience constructor loading a bundled asset PDF.
  factory PaperPdfViewer.asset(
    String assetPath, {
    Key? key,
    String? password,
    PaperPdfController? controller,
    int initialPage = 1,
    PaperPdfTheme theme = const PaperPdfTheme(),
    bool showDefaultControls = true,
    PaperPdfToolbarConfig toolbarConfig = const PaperPdfToolbarConfig(),
    PaperPdfGestureConfig gestureConfig = const PaperPdfGestureConfig(),
    PaperPdfCacheConfig cacheConfig = const PaperPdfCacheConfig(),
    ValueChanged<int>? onPageChanged,
    void Function(Uri url)? onExternalLinkTap,
  }) {
    return PaperPdfViewer(
      key: key,
      source: PaperPdfSource.asset(assetPath, password: password),
      controller: controller,
      initialPage: initialPage,
      theme: theme,
      showDefaultControls: showDefaultControls,
      toolbarConfig: toolbarConfig,
      gestureConfig: gestureConfig,
      cacheConfig: cacheConfig,
      onPageChanged: onPageChanged,
      onLinkTap: onExternalLinkTap == null
          ? null
          : (link) {
              if (link.url != null) onExternalLinkTap(link.url!);
            },
    );
  }

  /// Convenience constructor loading a remote HTTP/HTTPS PDF URL.
  factory PaperPdfViewer.network(
    String url, {
    Key? key,
    Map<String, String>? headers,
    String? corsProxyUrl,
    PaperPdfUrlTransformer? urlTransformer,
    String? password,
    PaperPdfController? controller,
    int initialPage = 1,
    PaperPdfTheme theme = const PaperPdfTheme(),
    bool showDefaultControls = true,
    PaperPdfToolbarConfig toolbarConfig = const PaperPdfToolbarConfig(),
    PaperPdfGestureConfig gestureConfig = const PaperPdfGestureConfig(),
    PaperPdfCacheConfig cacheConfig = const PaperPdfCacheConfig(),
    ValueChanged<int>? onPageChanged,
    void Function(Uri url)? onExternalLinkTap,
  }) {
    return PaperPdfViewer(
      key: key,
      source: PaperPdfSource.network(
        url,
        headers: headers,
        corsProxyUrl: corsProxyUrl,
        urlTransformer: urlTransformer,
        password: password,
      ),
      controller: controller,
      initialPage: initialPage,
      theme: theme,
      showDefaultControls: showDefaultControls,
      toolbarConfig: toolbarConfig,
      gestureConfig: gestureConfig,
      cacheConfig: cacheConfig,
      onPageChanged: onPageChanged,
      onLinkTap: onExternalLinkTap == null
          ? null
          : (link) {
              if (link.url != null) onExternalLinkTap(link.url!);
            },
    );
  }

  /// Source describing where to open the PDF from.
  final PaperPdfSource source;

  /// Optional controller for imperative navigation and runtime customization.
  final PaperPdfController? controller;

  /// Initial 1-based page opened after loading completes.
  final int initialPage;

  /// Minimum viewport width required for `PaperPdfLayoutMode.auto` to switch
  /// to double-page spread mode.
  final double doubleSpreadBreakpoint;

  /// Visual styling, color filters, shadows, and flip physics theme.
  final PaperPdfTheme theme;

  /// Memory budget and rendering pipeline configuration.
  final PaperPdfCacheConfig cacheConfig;

  /// Gesture, zoom, tap-zone, mouse, and keyboard settings.
  final PaperPdfGestureConfig gestureConfig;

  /// Configuration for built-in Material 3 controls.
  final PaperPdfToolbarConfig toolbarConfig;

  /// Whether to render the built-in HUD toolbars and overlays.
  final bool showDefaultControls;

  /// Optional custom transition builder replacing the built-in animation engine.
  final PaperPdfTransitionBuilder? transitionBuilder;

  /// Optional custom loading widget.
  final PaperPdfLoadingBuilder? loadingBuilder;

  /// Optional custom error widget.
  final PaperPdfErrorBuilder? errorBuilder;

  /// Optional custom password prompt widget.
  final PaperPdfPasswordBuilder? passwordBuilder;

  /// Optional replacement top bar (useful in headless or branded UIs).
  final PaperPdfChromeBuilder? toolbarBuilder;

  /// Optional replacement bottom bar (useful in headless or branded UIs).
  final PaperPdfChromeBuilder? bottomBarBuilder;

  /// Optional custom overlay widget stacked on each rendered PDF page.
  final PaperPdfPageOverlayBuilder? pageOverlayBuilder;

  /// Optional custom background builder behind the PDF sheets.
  final WidgetBuilder? backgroundBuilder;

  /// Invoked when the document finishes opening with total page count.
  final ValueChanged<int>? onDocumentLoaded;

  /// Invoked whenever the active 1-based page changes.
  final ValueChanged<int>? onPageChanged;

  /// Invoked whenever document opening fails.
  final ValueChanged<PaperPdfException>? onError;

  /// Invoked when the user taps an external link (internal links jump
  /// automatically unless handled here).
  final void Function(PaperPdfLink link)? onLinkTap;

  /// Zero-bloat sound/haptic hook invoked when the user grabs a page corner.
  final VoidCallback? onCornerGrab;

  /// Hook invoked when a page turn animation or drag starts.
  final void Function(int fromPage, PaperFlipDirection direction)? onFlipStart;

  /// Hook invoked after a page turn commits to its new page.
  final void Function(int newPage)? onFlipComplete;

  /// Hook invoked when a dragged turn snaps back without turning.
  final VoidCallback? onFlipCancel;

  /// Invoked whenever zoom scale changes.
  final ValueChanged<double>? onZoomChanged;

  /// Invoked when the fullscreen toggle is pressed.
  final ValueChanged<bool>? onFullscreenChanged;

  @override
  State<PaperPdfViewer> createState() => _PaperPdfViewerState();
}

class _PaperPdfViewerState extends State<PaperPdfViewer>
    with TickerProviderStateMixin
    implements PaperPdfControllerHost {
  late PaperPdfController _controller;
  late bool _ownsController;

  PdfDocumentAdapter? _adapter;
  PdfPageCache? _cache;
  PdfRenderScheduler? _scheduler;

  int _loadGeneration = 0;
  SpreadCalculator _spreads = SpreadCalculator(
    pageCount: 0,
    isDoubleSpread: false,
    readingDirection: PaperPdfReadingDirection.ltr,
  );
  int _spreadIndex = 0;
  double _lastViewportWidth = 0;
  bool _isDoubleSpread = false;

  // Cached per-page interactive links.
  final Map<int, List<PaperPdfLink>> _linksCache = <int, List<PaperPdfLink>>{};
  final Set<int> _loadingLinks = <int>{};

  // Interactive turn / animation state.
  late final AnimationController _turnAnim;
  PaperFlipDirection? _activeDirection;
  int? _targetSpreadIndex;
  bool _isDragging = false;
  bool _dragFromBottom = true;
  Offset? _dragPoint;
  Offset? _animStartDrag;
  Offset? _animEndDrag;
  double _animProgress = 0.0;
  double _animStartProgress = 0.0;
  double _animEndProgress = 0.0;
  Rect _lastBookRect = Rect.zero;
  Rect _lastTurningSheetRect = Rect.zero;
  bool _lastTurningFromRight = true;
  bool _committingTurn = false;

  // Desktop/web hover corner peek animation.
  late final AnimationController _peekAnim;
  bool _peekOnRight = true;

  // Zoom / pan state.
  final TransformationController _transformController =
      TransformationController();
  double _zoomScale = 1.0;

  // HUD visibility & auto-hide timer.
  bool _controlsVisible = true;
  Timer? _hideTimer;

  // Mouse wheel cooldown.
  DateTime _lastWheelTurn = DateTime.fromMillisecondsSinceEpoch(0);

  // Continuous scroll key.
  final GlobalKey<ContinuousPdfScrollViewState> _scrollViewKey =
      GlobalKey<ContinuousPdfScrollViewState>();

  // Focus node for keyboard shortcuts.
  final FocusNode _focusNode = FocusNode(debugLabel: 'PaperPdfViewer');

  // Track active retained images during a curl/flip frame so they cannot be
  // disposed mid-paint.
  final List<CachedPageImage> _frameRetained = <CachedPageImage>[];

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? PaperPdfController();
    _controller
      ..attachHost(this)
      ..addListener(_onControllerChanged);
    _controller.searchController.onNavigateToMatch = (match) {
      animateToPage(match.pageNumber);
    };

    _controlsVisible = widget.toolbarConfig.initiallyVisible;

    _turnAnim =
        AnimationController(
            vsync: this,
            duration: widget.theme.flipStyle.duration,
          )
          ..addListener(_onTurnAnimTick)
          ..addStatusListener(_onTurnAnimStatus);

    _peekAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _transformController.addListener(_onTransformChanged);
    _scheduleAutoHide();
    unawaited(_loadDocument());
  }

  @override
  void didUpdateWidget(covariant PaperPdfViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      oldWidget.controller?.detachHost(this);
      if (_ownsController) {
        _controller.dispose();
      }
      _ownsController = widget.controller == null;
      _controller = widget.controller ?? PaperPdfController();
      _controller
        ..attachHost(this)
        ..addListener(_onControllerChanged);
      _controller.searchController.onNavigateToMatch = (match) {
        animateToPage(match.pageNumber);
      };
    }
    if (oldWidget.theme.flipStyle.duration != widget.theme.flipStyle.duration) {
      _turnAnim.duration = widget.theme.flipStyle.duration;
    }
    if (oldWidget.source != widget.source) {
      unawaited(_loadDocument());
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _rebuildSpreads(preservePage: _controller.currentPage);
    setState(() {});
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _zoomScale).abs() > 0.01) {
      _zoomScale = scale;
      _controller.updateState(zoomScale: scale);
      widget.onZoomChanged?.call(scale);
      if (mounted) setState(() {});
    }
  }

  Future<void> _loadDocument({String? password}) async {
    final generation = ++_loadGeneration;
    _cancelActiveTurn();
    _linksCache.clear();
    _loadingLinks.clear();
    _releaseFrameImages();

    _controller.updateState(
      loadState: PaperPdfLoadState.loading,
      clearError: true,
      clearProgress: true,
      passwordError: false,
    );

    final oldAdapter = _adapter;
    final oldScheduler = _scheduler;
    final oldCache = _cache;
    _adapter = null;
    _scheduler = null;
    _cache = null;
    _controller.searchController.attachAdapter(null);

    oldScheduler?.dispose();
    oldCache?.dispose();
    if (oldAdapter != null) {
      unawaited(oldAdapter.dispose());
    }

    try {
      final adapter = await openWithPdfrx(
        widget.source,
        password: password,
        onProgress: (progress) {
          if (!mounted || generation != _loadGeneration) return;
          _controller.updateState(loadProgress: progress);
        },
      );
      if (!mounted || generation != _loadGeneration) {
        await adapter.dispose();
        return;
      }

      final cache = PdfPageCache(
        maxMemoryBytes: widget.cacheConfig.effectiveMaxMemoryBytes,
      );
      final scheduler = PdfRenderScheduler(
        adapter: adapter,
        cache: cache,
        maxConcurrentRenders: widget.cacheConfig.maxConcurrentRenders,
      )..addListener(_onSchedulerUpdated);

      _adapter = adapter;
      _cache = cache;
      _scheduler = scheduler;
      _controller.searchController.attachAdapter(adapter);

      final startPage = widget.initialPage
          .clamp(1, math.max<int>(1, adapter.pageCount))
          .toInt();
      _rebuildSpreads(preservePage: startPage);

      _controller.updateState(
        loadState: PaperPdfLoadState.loaded,
        clearProgress: true,
        pageCount: adapter.pageCount,
        currentPage: startPage,
        visiblePages: _spreads.spreadAt(_spreadIndex).pages,
        passwordError: false,
      );

      widget.onDocumentLoaded?.call(adapter.pageCount);
      _prefetchNeighbors();
      _loadLinksForVisiblePages();

      // Load Table of Contents asynchronously without blocking first paint.
      unawaited(
        adapter
            .loadOutline()
            .then((items) {
              if (!mounted || generation != _loadGeneration) return;
              _controller.updateState(outline: items);
            })
            .catchError((_) {}),
      );

      if (mounted) setState(() {});
    } on PaperPdfPasswordException catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      _controller.updateState(
        loadState: PaperPdfLoadState.passwordRequired,
        lastError: e,
        passwordError: e.isWrongPassword,
        clearProgress: true,
      );
      if (mounted) setState(() {});
    } on PaperPdfException catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      _controller.updateState(
        loadState: PaperPdfLoadState.error,
        lastError: e,
        clearProgress: true,
      );
      widget.onError?.call(e);
      if (mounted) setState(() {});
    } catch (e, st) {
      if (!mounted || generation != _loadGeneration) return;
      final wrapped = PaperPdfUnknownException(
        e.toString(),
        cause: e,
        stackTrace: st,
      );
      _controller.updateState(
        loadState: PaperPdfLoadState.error,
        lastError: wrapped,
        clearProgress: true,
      );
      widget.onError?.call(wrapped);
      if (mounted) setState(() {});
    }
  }

  void _onSchedulerUpdated() {
    if (!mounted) return;
    setState(() {});
  }

  void _rebuildSpreads({required int preservePage}) {
    final pageCount = _adapter?.pageCount ?? 0;
    final useDouble = SpreadCalculator.resolveDoubleSpread(
      layoutMode: _controller.layoutMode,
      viewportWidth: _lastViewportWidth > 0 ? _lastViewportWidth : 400,
      breakpoint: widget.doubleSpreadBreakpoint,
    );
    _isDoubleSpread = useDouble;
    _spreads = SpreadCalculator(
      pageCount: pageCount,
      isDoubleSpread: useDouble,
      readingDirection: _controller.readingDirection,
      coverPageSingle: _controller.coverPageSingle,
    );
    _spreadIndex = _spreads.spreadIndexForPage(preservePage);
    if (pageCount > 0) {
      _controller.updateState(
        visiblePages: _spreads.spreadAt(_spreadIndex).pages,
      );
    }
  }

  void _prefetchNeighbors() {
    final scheduler = _scheduler;
    final adapter = _adapter;
    if (scheduler == null || adapter == null || adapter.pageCount == 0) return;

    final radius = widget.cacheConfig.preloadRadius;
    final keep = <int>{};
    final dpr = mounted ? MediaQuery.devicePixelRatioOf(context) : 2.0;
    final pageW = _lastTurningSheetRect.isEmpty
        ? (_lastViewportWidth > 0 ? _lastViewportWidth : 420.0)
        : _lastTurningSheetRect.width;
    final displayPx = PdfRenderScheduler.bucketWidth(
      pageW * dpr,
      maxWidth: widget.cacheConfig.maxRenderWidth,
    );

    for (var s = _spreadIndex - radius; s <= _spreadIndex + radius; s++) {
      if (s < 0 || s >= _spreads.spreadCount) continue;
      final spread = _spreads.spreadAt(s);
      for (final p in spread.pages) {
        keep.add(p);
        final dist = (s - _spreadIndex).abs();
        unawaited(
          scheduler.request(
            pageNumber: p,
            targetWidth: dist == 0
                ? widget.cacheConfig.thumbnailWidth
                : widget.cacheConfig.thumbnailWidth,
            tier: PdfRenderTier.thumbnail,
            priority: dist == 0
                ? PdfRenderPriority.visibleThumbnail
                : PdfRenderPriority.preloadThumbnail,
            backgroundColor: widget.theme.pagePaperColor,
          ),
        );
        if (dist <= 1) {
          unawaited(
            scheduler.request(
              pageNumber: p,
              targetWidth: displayPx,
              tier: PdfRenderTier.display,
              priority: dist == 0
                  ? PdfRenderPriority.visible
                  : PdfRenderPriority.adjacent,
              backgroundColor: widget.theme.pagePaperColor,
            ),
          );
        }
      }
    }
    scheduler.cancelOutside(keep);
  }

  void _loadLinksForVisiblePages() {
    if (!widget.gestureConfig.enableLinks) return;
    final adapter = _adapter;
    if (adapter == null) return;
    final gen = _loadGeneration;
    for (final pageNum in _spreads.spreadAt(_spreadIndex).pages) {
      if (_linksCache.containsKey(pageNum) || _loadingLinks.contains(pageNum)) {
        continue;
      }
      _loadingLinks.add(pageNum);
      unawaited(
        adapter
            .loadLinks(
              pageNum,
              autoDetectLinks: widget.gestureConfig.autoDetectLinks,
            )
            .then((links) {
              _loadingLinks.remove(pageNum);
              if (!mounted || gen != _loadGeneration) return;
              _linksCache[pageNum] = links;
              setState(() {});
            })
            .catchError((_) {
              _loadingLinks.remove(pageNum);
            }),
      );
    }
  }

  // ---- Controller Host Commands ----

  @override
  void jumpToPage(int pageNumber) {
    final adapter = _adapter;
    if (adapter == null || adapter.pageCount == 0) return;
    final clamped = pageNumber.clamp(1, adapter.pageCount);
    _cancelActiveTurn();
    if (_controller.animationMode == PaperPdfAnimationMode.continuousScroll) {
      _scrollViewKey.currentState?.jumpToPage(clamped);
      _commitPageUpdate(clamped);
      return;
    }
    _spreadIndex = _spreads.spreadIndexForPage(clamped);
    final spread = _spreads.spreadAt(_spreadIndex);
    _commitPageUpdate(spread.primaryPage(_controller.readingDirection));
  }

  @override
  void animateToPage(int pageNumber) {
    final adapter = _adapter;
    if (adapter == null || adapter.pageCount == 0) return;
    final clamped = pageNumber.clamp(1, adapter.pageCount);
    if (_controller.animationMode == PaperPdfAnimationMode.continuousScroll) {
      unawaited(_scrollViewKey.currentState?.animateToPage(clamped));
      _commitPageUpdate(clamped);
      return;
    }
    final destSpread = _spreads.spreadIndexForPage(clamped);
    if (destSpread == _spreadIndex) return;
    final direction = destSpread > _spreadIndex
        ? PaperFlipDirection.forward
        : PaperFlipDirection.backward;
    _startProgrammaticTurn(destSpread, direction);
  }

  @override
  void nextPage() {
    if (_spreadIndex + 1 >= _spreads.spreadCount) return;
    _startProgrammaticTurn(_spreadIndex + 1, PaperFlipDirection.forward);
  }

  @override
  void previousPage() {
    if (_spreadIndex - 1 < 0) return;
    _startProgrammaticTurn(_spreadIndex - 1, PaperFlipDirection.backward);
  }

  @override
  void setZoom(double scale) {
    final clamped = scale.clamp(
      widget.gestureConfig.minZoom,
      widget.gestureConfig.maxZoom,
    );
    _transformController.value = Matrix4.diagonal3Values(clamped, clamped, 1.0);
  }

  @override
  void resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  @override
  void retry() {
    unawaited(_loadDocument());
  }

  @override
  void submitPassword(String password) {
    unawaited(_loadDocument(password: password));
  }

  @override
  void toggleFullscreen() {
    final next = !_controller.isFullscreen;
    _controller.updateState(isFullscreen: next);
    widget.onFullscreenChanged?.call(next);
  }

  // ---- Turn / Curl Mechanics ----

  PaperPdfAnimationMode _effectiveAnimationMode(BuildContext context) {
    final configured = _controller.animationMode;
    if (widget.gestureConfig.respectReducedMotion &&
        MediaQuery.disableAnimationsOf(context)) {
      return PaperPdfAnimationMode.none;
    }
    return configured;
  }

  void _startProgrammaticTurn(int targetSpread, PaperFlipDirection direction) {
    if (_targetSpreadIndex != null) {
      // Commit previous turn immediately so rapid taps feel snappy.
      _spreadIndex = _targetSpreadIndex!;
      _cancelActiveTurn();
    }
    if (targetSpread < 0 || targetSpread >= _spreads.spreadCount) return;

    final mode = _effectiveAnimationMode(context);
    if (mode == PaperPdfAnimationMode.none) {
      _spreadIndex = targetSpread;
      final p = _spreads
          .spreadAt(_spreadIndex)
          .primaryPage(_controller.readingDirection);
      _commitPageUpdate(p);
      widget.onFlipComplete?.call(p);
      return;
    }

    _activeDirection = direction;
    _targetSpreadIndex = targetSpread;
    _isDragging = false;
    _committingTurn = true;
    _dragFromBottom = true;
    _lastTurningFromRight = _shouldTurnFromRight(direction);

    _controller.updateState(isFlipping: true);
    widget.onFlipStart?.call(_controller.currentPage, direction);

    if (mode == PaperPdfAnimationMode.pageCurl &&
        !_lastTurningSheetRect.isEmpty) {
      _animStartDrag = CurlGeometry.progressToDragPoint(
        sheetRect: _lastTurningSheetRect,
        progress: 0.0,
        isFromRight: _lastTurningFromRight,
        isFromBottom: _dragFromBottom,
      );
      _animEndDrag = CurlGeometry.progressToDragPoint(
        sheetRect: _lastTurningSheetRect,
        progress: 1.0,
        isFromRight: _lastTurningFromRight,
        isFromBottom: _dragFromBottom,
      );
    }

    _animStartProgress = 0.0;
    _animEndProgress = 1.0;
    _animProgress = 0.0;
    _turnAnim.duration = widget.theme.flipStyle.duration;
    unawaited(_turnAnim.forward(from: 0.0));
    setState(() {});
  }

  bool _shouldTurnFromRight(PaperFlipDirection direction) {
    final isRtl = _controller.readingDirection == PaperPdfReadingDirection.rtl;
    return direction == PaperFlipDirection.forward ? !isRtl : isRtl;
  }

  void _onTurnAnimTick() {
    if (!mounted) return;
    final curved = widget.theme.flipStyle.snapCurve.transform(_turnAnim.value);
    _animProgress = ui.lerpDouble(
      _animStartProgress,
      _animEndProgress,
      curved,
    )!;
    if (_animStartDrag != null && _animEndDrag != null) {
      _dragPoint = Offset.lerp(_animStartDrag, _animEndDrag, curved);
    }
    setState(() {});
  }

  void _onTurnAnimStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final committed = _committingTurn;
    final dest = _targetSpreadIndex;
    _activeDirection = null;
    _targetSpreadIndex = null;
    _dragPoint = null;
    _animStartDrag = null;
    _animEndDrag = null;
    _animProgress = 0.0;
    _isDragging = false;
    _controller.updateState(isFlipping: false);

    if (committed && dest != null) {
      _spreadIndex = dest;
      final newPage = _spreads
          .spreadAt(_spreadIndex)
          .primaryPage(_controller.readingDirection);
      _commitPageUpdate(newPage);
      widget.onFlipComplete?.call(newPage);
    } else {
      widget.onFlipCancel?.call();
    }
    if (mounted) setState(() {});
  }

  void _cancelActiveTurn() {
    _turnAnim.stop();
    _activeDirection = null;
    _targetSpreadIndex = null;
    _dragPoint = null;
    _animStartDrag = null;
    _animEndDrag = null;
    _animProgress = 0.0;
    _isDragging = false;
    _controller.updateState(isFlipping: false);
  }

  void _commitPageUpdate(int newPage) {
    final spread = _spreads.spreadAt(_spreadIndex);
    _controller.updateState(currentPage: newPage, visiblePages: spread.pages);
    widget.onPageChanged?.call(newPage);
    if (mounted) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          'Page $newPage of ${_controller.pageCount}',
          Directionality.of(context),
        ),
      );
    }
    _prefetchNeighbors();
    _loadLinksForVisiblePages();
    if (mounted) setState(() {});
  }

  // ---- Gesture Handling ----

  void _onHorizontalDragStart(DragStartDetails details, Rect bookRect) {
    if (!widget.gestureConfig.enableSwipeToTurn || _zoomScale > 1.02) return;
    if (_controller.animationMode == PaperPdfAnimationMode.continuousScroll) {
      return;
    }

    final local = details.localPosition;
    final isRtl = _controller.readingDirection == PaperPdfReadingDirection.rtl;
    final onRightHalf = local.dx >= bookRect.center.dx;

    final PaperFlipDirection dir;
    if (onRightHalf) {
      dir = isRtl ? PaperFlipDirection.backward : PaperFlipDirection.forward;
    } else {
      dir = isRtl ? PaperFlipDirection.forward : PaperFlipDirection.backward;
    }

    final target = dir == PaperFlipDirection.forward
        ? _spreadIndex + 1
        : _spreadIndex - 1;
    if (target < 0 || target >= _spreads.spreadCount) return;

    _turnAnim.stop();
    _activeDirection = dir;
    _targetSpreadIndex = target;
    _isDragging = true;
    _lastTurningFromRight = _shouldTurnFromRight(dir);
    _dragFromBottom = local.dy >= bookRect.center.dy;
    _dragPoint = local;
    _animProgress = 0.0;

    if (widget.gestureConfig.enableHaptics) {
      unawaited(HapticFeedback.selectionClick());
    }
    widget.onCornerGrab?.call();
    widget.onFlipStart?.call(_controller.currentPage, dir);
    _controller.updateState(isFlipping: true);
    setState(() {});
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, Rect sheetRect) {
    if (!_isDragging || _activeDirection == null) return;
    final local = details.localPosition;
    _dragPoint = local;
    final w = math.max(sheetRect.width, 1.0);
    final cornerX = _lastTurningFromRight ? sheetRect.right : sheetRect.left;
    final travel =
        ((cornerX - local.dx) * (_lastTurningFromRight ? 1 : -1)) /
        (w * (_isDoubleSpread ? 2.0 : 1.0));
    _animProgress = travel.clamp(0.0, 1.0);
    setState(() {});
  }

  void _onHorizontalDragEnd(DragEndDetails details, Rect sheetRect) {
    if (!_isDragging ||
        _activeDirection == null ||
        _targetSpreadIndex == null) {
      return;
    }
    _isDragging = false;
    final velocity = details.primaryVelocity ?? 0.0;
    final style = widget.theme.flipStyle;

    final forwardVelocity = _lastTurningFromRight ? -velocity : velocity;
    final shouldCommit =
        forwardVelocity >= style.flingVelocityThreshold ||
        (forwardVelocity > -style.flingVelocityThreshold &&
            _animProgress >= style.completionThreshold);

    _committingTurn = shouldCommit;
    _animStartProgress = _animProgress;
    _animEndProgress = shouldCommit ? 1.0 : 0.0;

    _animStartDrag =
        _dragPoint ??
        CurlGeometry.progressToDragPoint(
          sheetRect: sheetRect,
          progress: _animProgress,
          isFromRight: _lastTurningFromRight,
          isFromBottom: _dragFromBottom,
        );
    _animEndDrag = CurlGeometry.progressToDragPoint(
      sheetRect: sheetRect,
      progress: _animEndProgress,
      isFromRight: _lastTurningFromRight,
      isFromBottom: _dragFromBottom,
    );

    if (shouldCommit && widget.gestureConfig.enableHaptics) {
      unawaited(HapticFeedback.lightImpact());
    }

    final remainingMs =
        (style.duration.inMilliseconds *
                (shouldCommit ? (1.0 - _animProgress) : _animProgress) *
                0.85)
            .round()
            .clamp(160, style.duration.inMilliseconds);
    _turnAnim.duration = Duration(milliseconds: remainingMs);
    unawaited(_turnAnim.forward(from: 0.0));
  }

  void _onTapUp(TapUpDetails details, Size viewportSize) {
    if (!widget.gestureConfig.enableTapZones || _zoomScale > 1.05) {
      _toggleControls();
      return;
    }
    final fraction = widget.gestureConfig.tapZoneFraction;
    final x = details.localPosition.dx;
    final isRtl = _controller.readingDirection == PaperPdfReadingDirection.rtl;

    if (fraction > 0 && x <= viewportSize.width * fraction) {
      if (isRtl) {
        nextPage();
      } else {
        previousPage();
      }
      return;
    }
    if (fraction > 0 && x >= viewportSize.width * (1.0 - fraction)) {
      if (isRtl) {
        previousPage();
      } else {
        nextPage();
      }
      return;
    }
    _toggleControls();
  }

  void _onDoubleTapDown(TapDownDetails details) {
    if (!widget.gestureConfig.enableZoom) return;
    if (_zoomScale > 1.05) {
      resetZoom();
      return;
    }
    final scale = widget.gestureConfig.doubleTapZoomScale;
    final pos = details.localPosition;
    final matrix = Matrix4.identity()
      ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    _transformController.value = matrix;
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (_controller.animationMode == PaperPdfAnimationMode.continuousScroll) {
      return;
    }

    final isCtrlOrMeta =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (isCtrlOrMeta && widget.gestureConfig.enableZoom) {
      final delta = event.scrollDelta.dy > 0 ? -0.2 : 0.2;
      setZoom(_zoomScale + delta);
      return;
    }

    if (!widget.gestureConfig.enableMouseWheelTurn || _zoomScale > 1.02) return;
    final now = DateTime.now();
    if (now.difference(_lastWheelTurn) <
        widget.gestureConfig.mouseWheelDebounce) {
      return;
    }
    if (event.scrollDelta.dy.abs() < 12) return;
    _lastWheelTurn = now;
    if (event.scrollDelta.dy > 0) {
      nextPage();
    } else {
      previousPage();
    }
  }

  void _onMouseHover(PointerHoverEvent event, Rect bookRect) {
    if (!widget.theme.flipStyle.showCornerPeek || _isDragging) return;
    if (_zoomScale > 1.02 || bookRect.isEmpty) return;

    const cornerZone = 96.0;
    final nearBR =
        (event.localPosition - bookRect.bottomRight).distance < cornerZone;
    final nearBL =
        (event.localPosition - bookRect.bottomLeft).distance < cornerZone;

    if (nearBR || nearBL) {
      final nextSide = nearBR;
      if (_peekOnRight != nextSide) {
        _peekOnRight = nextSide;
      }
      if (_peekAnim.status != AnimationStatus.forward &&
          _peekAnim.status != AnimationStatus.completed) {
        unawaited(_peekAnim.forward());
      }
    } else if (_peekAnim.value > 0) {
      unawaited(_peekAnim.reverse());
    }
  }

  void _toggleControls() {
    if (!widget.showDefaultControls &&
        widget.toolbarBuilder == null &&
        widget.bottomBarBuilder == null) {
      return;
    }
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) {
      _scheduleAutoHide();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _scheduleAutoHide() {
    _hideTimer?.cancel();
    final delay = widget.toolbarConfig.autoHideDelay;
    if (delay == null || !_controlsVisible) return;
    _hideTimer = Timer(delay, () {
      if (!mounted) return;
      if (_controller.isSearchVisible || _controller.isThumbnailsVisible) {
        return;
      }
      setState(() => _controlsVisible = false);
    });
  }

  void _handleLinkTap(PaperPdfLink link) {
    if (widget.onLinkTap != null) {
      widget.onLinkTap!(link);
      return;
    }
    if (link.isInternal && link.destinationPageNumber != null) {
      animateToPage(link.destinationPageNumber!);
    }
  }

  void _openOutlineSheet() {
    _hideTimer?.cancel();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: false,
        builder: (_) => PaperPdfOutlineSheet(
          outline: _controller.outline,
          bookmarkStore: _controller.bookmarkStore,
          currentPage: _controller.currentPage,
          onSelectPage: animateToPage,
        ),
      ),
    );
  }

  void _openSettingsSheet() {
    _hideTimer?.cancel();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => PaperPdfSettingsSheet(controller: _controller),
      ),
    );
  }

  void _releaseFrameImages() {
    for (final entry in _frameRetained) {
      entry.release();
    }
    _frameRetained.clear();
  }

  ui.Image? _acquireImage(int? pageNumber) {
    if (pageNumber == null || _cache == null) return null;
    final entry = _cache!.getBestForPage(pageNumber);
    if (entry == null || !entry.isValid) return null;
    entry.retain();
    _frameRetained.add(entry);
    return entry.image;
  }

  @override
  void dispose() {
    _loadGeneration++;
    _hideTimer?.cancel();
    _turnAnim.dispose();
    _peekAnim.dispose();
    _transformController.dispose();
    _focusNode.dispose();
    _releaseFrameImages();
    _controller.removeListener(_onControllerChanged);
    _controller.detachHost(this);
    if (_ownsController) {
      _controller.dispose();
    }
    _scheduler?.removeListener(_onSchedulerUpdated);
    _scheduler?.dispose();
    _cache?.dispose();
    final adapter = _adapter;
    if (adapter != null) {
      unawaited(adapter.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgDecoration = widget.theme.backgroundGradient != null
        ? BoxDecoration(gradient: widget.theme.backgroundGradient)
        : BoxDecoration(color: widget.theme.backgroundColor);

    final core = DecoratedBox(
      decoration: bgDecoration,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.backgroundBuilder != null)
            widget.backgroundBuilder!(context),
          _buildBody(context),
          if (_controller.loadState == PaperPdfLoadState.loaded) ...[
            if (widget.toolbarBuilder != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: widget.toolbarBuilder!(context, _controller),
              )
            else if (widget.showDefaultControls &&
                widget.toolbarConfig.showTopBar)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: _controlsVisible ? 0 : -110,
                left: 0,
                right: 0,
                child: PaperPdfTopToolbar(
                  controller: _controller,
                  config: widget.toolbarConfig,
                  theme: widget.theme,
                  onOpenOutline: _openOutlineSheet,
                  onOpenSettings: _openSettingsSheet,
                ),
              ),
            if (widget.showDefaultControls && _controller.isSearchVisible)
              Positioned(
                top:
                    (_controlsVisible ? 64 : 16) +
                    MediaQuery.paddingOf(context).top,
                left: 16,
                right: 16,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: PaperPdfSearchBarOverlay(
                      searchController: _controller.searchController,
                      backgroundColor: widget.theme.toolbarColor,
                      foregroundColor: widget.theme.toolbarForegroundColor,
                      onClose: () => _controller.setSearchVisible(false),
                    ),
                  ),
                ),
              ),
            if (widget.bottomBarBuilder != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: widget.bottomBarBuilder!(context, _controller),
              )
            else if (widget.showDefaultControls) ...[
              if (_controller.isThumbnailsVisible &&
                  _adapter != null &&
                  _scheduler != null)
                Positioned(
                  bottom: _controlsVisible ? 68 : 0,
                  left: 0,
                  right: 0,
                  child: PaperPdfThumbnailStrip(
                    pages: _adapter!.pages,
                    scheduler: _scheduler!,
                    theme: widget.theme,
                    colorFilter: widget.theme.resolveColorFilter(
                      _controller.colorFilterPreset,
                    ),
                    currentPage: _controller.currentPage,
                    visiblePages: _controller.visiblePages,
                    onSelectPage: animateToPage,
                  ),
                ),
              if (widget.toolbarConfig.showBottomBar)
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  bottom: _controlsVisible ? 0 : -110,
                  left: 0,
                  right: 0,
                  child: PaperPdfBottomToolbar(
                    controller: _controller,
                    config: widget.toolbarConfig,
                    theme: widget.theme,
                  ),
                ),
            ],
          ],
        ],
      ),
    );

    if (!widget.gestureConfig.enableKeyboardShortcuts) {
      return core;
    }

    return Shortcuts(
      shortcuts: buildPaperPdfShortcuts(_controller.readingDirection),
      child: Actions(
        actions: <Type, Action<Intent>>{
          PaperNextPageIntent: CallbackAction<PaperNextPageIntent>(
            onInvoke: (_) {
              nextPage();
              return null;
            },
          ),
          PaperPreviousPageIntent: CallbackAction<PaperPreviousPageIntent>(
            onInvoke: (_) {
              previousPage();
              return null;
            },
          ),
          PaperFirstPageIntent: CallbackAction<PaperFirstPageIntent>(
            onInvoke: (_) {
              animateToPage(1);
              return null;
            },
          ),
          PaperLastPageIntent: CallbackAction<PaperLastPageIntent>(
            onInvoke: (_) {
              animateToPage(_controller.pageCount);
              return null;
            },
          ),
          PaperZoomInIntent: CallbackAction<PaperZoomInIntent>(
            onInvoke: (_) {
              setZoom(_zoomScale + 0.4);
              return null;
            },
          ),
          PaperZoomOutIntent: CallbackAction<PaperZoomOutIntent>(
            onInvoke: (_) {
              setZoom(_zoomScale - 0.4);
              return null;
            },
          ),
          PaperZoomResetIntent: CallbackAction<PaperZoomResetIntent>(
            onInvoke: (_) {
              resetZoom();
              return null;
            },
          ),
          PaperOpenSearchIntent: CallbackAction<PaperOpenSearchIntent>(
            onInvoke: (_) {
              _controller.setSearchVisible(true);
              return null;
            },
          ),
          PaperDismissIntent: CallbackAction<PaperDismissIntent>(
            onInvoke: (_) {
              if (_controller.isSearchVisible) {
                _controller.setSearchVisible(false);
              } else if (_controller.isThumbnailsVisible) {
                _controller.setThumbnailsVisible(false);
              } else if (_controller.isFullscreen) {
                toggleFullscreen();
              }
              return null;
            },
          ),
        },
        child: Focus(focusNode: _focusNode, autofocus: true, child: core),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (_controller.loadState) {
      case PaperPdfLoadState.idle:
      case PaperPdfLoadState.loading:
        return widget.loadingBuilder?.call(context, _controller.loadProgress) ??
            PaperPdfLoadingView(progress: _controller.loadProgress);
      case PaperPdfLoadState.passwordRequired:
        return widget.passwordBuilder?.call(
              context,
              _controller.hasPasswordError,
              submitPassword,
            ) ??
            PaperPdfPasswordView(
              isWrongPassword: _controller.hasPasswordError,
              onSubmit: submitPassword,
            );
      case PaperPdfLoadState.error:
        final error =
            _controller.lastError ??
            const PaperPdfUnknownException('Unknown error.');
        return widget.errorBuilder?.call(context, error, retry) ??
            PaperPdfErrorView(error: error, onRetry: retry);
      case PaperPdfLoadState.loaded:
        final adapter = _adapter;
        final scheduler = _scheduler;
        if (adapter == null || scheduler == null || adapter.pageCount == 0) {
          return const Center(child: Text('This PDF contains no pages.'));
        }
        return _buildLoadedViewer(context, adapter, scheduler);
    }
  }

  Widget _buildLoadedViewer(
    BuildContext context,
    PdfDocumentAdapter adapter,
    PdfRenderScheduler scheduler,
  ) {
    final colorFilter = widget.theme.resolveColorFilter(
      _controller.colorFilterPreset,
    );

    if (_effectiveAnimationMode(context) ==
        PaperPdfAnimationMode.continuousScroll) {
      return ContinuousPdfScrollView(
        key: _scrollViewKey,
        pages: adapter.pages,
        scheduler: scheduler,
        theme: widget.theme,
        colorFilter: colorFilter,
        axis: _controller.scrollAxis,
        readingDirection: _controller.readingDirection,
        fitMode: _controller.fitMode,
        initialPage: _controller.currentPage,
        onCurrentPageChanged: (page) {
          _controller.updateState(currentPage: page, visiblePages: [page]);
          widget.onPageChanged?.call(page);
        },
        searchMatchesForPage: _controller.searchController.matchesForPage,
        activeSearchMatch: _controller.searchController.currentMatch,
        linksForPage: (p) => _linksCache[p] ?? const [],
        enableLinks: widget.gestureConfig.enableLinks,
        onLinkTap: _handleLinkTap,
        overlayBuilder: widget.pageOverlayBuilder,
        onTapCenter: _toggleControls,
        zoomScale: _zoomScale,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportSize = constraints.biggest;
        if ((viewportSize.width - _lastViewportWidth).abs() > 1) {
          _lastViewportWidth = viewportSize.width;
          final desiredDouble = SpreadCalculator.resolveDoubleSpread(
            layoutMode: _controller.layoutMode,
            viewportWidth: viewportSize.width,
            breakpoint: widget.doubleSpreadBreakpoint,
          );
          if (desiredDouble != _isDoubleSpread) {
            final keepPage = _controller.currentPage;
            _isDoubleSpread = desiredDouble;
            _spreads = SpreadCalculator(
              pageCount: adapter.pageCount,
              isDoubleSpread: desiredDouble,
              readingDirection: _controller.readingDirection,
              coverPageSingle: _controller.coverPageSingle,
            );
            _spreadIndex = _spreads.spreadIndexForPage(keepPage);
          }
        }

        final paddedSize = Size(
          math.max(1, viewportSize.width - widget.theme.pagePadding.horizontal),
          math.max(1, viewportSize.height - widget.theme.pagePadding.vertical),
        );
        final currentSpread = _spreads.spreadAt(_spreadIndex);
        final rawSlots = currentSpread.computeSlotRects(
          availableSize: paddedSize,
          pageInfos: adapter.pages,
          fitMode: _controller.fitMode,
          gutterGap: widget.theme.flipStyle.gutterGap,
        );
        final shift = Offset(
          widget.theme.pagePadding.left,
          widget.theme.pagePadding.top,
        );
        final leftRect = rawSlots.leftRect?.shift(shift);
        final rightRect = rawSlots.rightRect?.shift(shift);
        final bookRect = rawSlots.bookRect.shift(shift);
        _lastBookRect = bookRect;

        final turningRect = _isDoubleSpread
            ? (_lastTurningFromRight
                  ? (rightRect ??
                        Rect.fromLTWH(
                          bookRect.center.dx,
                          bookRect.top,
                          bookRect.width / 2,
                          bookRect.height,
                        ))
                  : (leftRect ??
                        Rect.fromLTWH(
                          bookRect.left,
                          bookRect.top,
                          bookRect.width / 2,
                          bookRect.height,
                        )))
            : bookRect;
        _lastTurningSheetRect = turningRect;

        final isFlipping = _targetSpreadIndex != null;
        final mode = _effectiveAnimationMode(context);

        Widget stage;
        if (isFlipping && widget.transitionBuilder != null) {
          final targetSpread = _spreads.spreadAt(_targetSpreadIndex!);
          stage = widget.transitionBuilder!(
            context,
            PaperPdfTransitionContext(
              progress: _animProgress,
              direction: _activeDirection ?? PaperFlipDirection.forward,
              readingDirection: _controller.readingDirection,
              isDragging: _isDragging,
              dragPosition: _dragPoint,
              viewportSize: viewportSize,
              currentSpreadWidget: _buildSpreadWidgets(
                spread: currentSpread,
                leftRect: leftRect,
                rightRect: rightRect,
                adapter: adapter,
                scheduler: scheduler,
                colorFilter: colorFilter,
              ),
              targetSpreadWidget: _buildSpreadWidgets(
                spread: targetSpread,
                leftRect: leftRect,
                rightRect: rightRect,
                adapter: adapter,
                scheduler: scheduler,
                colorFilter: colorFilter,
              ),
            ),
          );
        } else if (isFlipping && mode == PaperPdfAnimationMode.pageCurl) {
          stage = _buildPageCurlFrame(
            currentSpread: currentSpread,
            targetSpread: _spreads.spreadAt(_targetSpreadIndex!),
            bookRect: bookRect,
            leftRect: leftRect,
            rightRect: rightRect,
            turningRect: turningRect,
            colorFilter: colorFilter,
          );
        } else if (isFlipping && mode == PaperPdfAnimationMode.bookFlip3D) {
          stage = _buildBookFlip3DFrame(
            currentSpread: currentSpread,
            targetSpread: _spreads.spreadAt(_targetSpreadIndex!),
            bookRect: bookRect,
            leftRect: leftRect,
            rightRect: rightRect,
            turningRect: turningRect,
            colorFilter: colorFilter,
          );
        } else if (isFlipping && mode == PaperPdfAnimationMode.slide) {
          stage = _buildSlideFrame(
            viewportSize: viewportSize,
            currentSpread: currentSpread,
            targetSpread: _spreads.spreadAt(_targetSpreadIndex!),
            leftRect: leftRect,
            rightRect: rightRect,
            adapter: adapter,
            scheduler: scheduler,
            colorFilter: colorFilter,
          );
        } else if (isFlipping && mode == PaperPdfAnimationMode.fade) {
          stage = _buildFadeFrame(
            currentSpread: currentSpread,
            targetSpread: _spreads.spreadAt(_targetSpreadIndex!),
            leftRect: leftRect,
            rightRect: rightRect,
            adapter: adapter,
            scheduler: scheduler,
            colorFilter: colorFilter,
          );
        } else {
          stage = _buildSpreadWidgets(
            spread: currentSpread,
            leftRect: leftRect,
            rightRect: rightRect,
            adapter: adapter,
            scheduler: scheduler,
            colorFilter: colorFilter,
          );
        }

        final framed = Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _peekAnim,
              builder: (_, _) => CustomPaint(
                painter: PdfBookChromePainter(
                  bookRect: bookRect,
                  pageCount: adapter.pageCount,
                  currentPage: _controller.currentPage,
                  readingDirection: _controller.readingDirection,
                  isDoubleSpread: _isDoubleSpread,
                  theme: widget.theme,
                  cornerPeekAmount: _peekAnim.value,
                  peekOnRight: _peekOnRight,
                ),
              ),
            ),
            stage,
          ],
        );

        final interactive = MouseRegion(
          onHover: (e) => _onMouseHover(e, _lastBookRect),
          onExit: (_) {
            if (_peekAnim.value > 0) unawaited(_peekAnim.reverse());
          },
          child: Listener(
            onPointerSignal: _onPointerSignal,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapUp: (d) => _onTapUp(d, viewportSize),
              onDoubleTapDown: _onDoubleTapDown,
              onDoubleTap: () {},
              onHorizontalDragStart: (d) => _onHorizontalDragStart(d, bookRect),
              onHorizontalDragUpdate: (d) =>
                  _onHorizontalDragUpdate(d, turningRect),
              onHorizontalDragEnd: (d) => _onHorizontalDragEnd(d, turningRect),
              child: framed,
            ),
          ),
        );

        if (!widget.gestureConfig.enableZoom) return interactive;

        return InteractiveViewer(
          transformationController: _transformController,
          panEnabled: _zoomScale > 1.02,
          minScale: widget.gestureConfig.minZoom,
          maxScale: widget.gestureConfig.maxZoom,
          child: interactive,
        );
      },
    );
  }

  Widget _buildSpreadWidgets({
    required PaperSpread spread,
    required Rect? leftRect,
    required Rect? rightRect,
    required PdfDocumentAdapter adapter,
    required PdfRenderScheduler scheduler,
    required ColorFilter? colorFilter,
  }) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final zoomBoost = _zoomScale > widget.cacheConfig.zoomRerenderScaleThreshold
        ? _zoomScale.clamp(1.0, 2.5)
        : 1.0;

    Widget buildSlot(int pageNum, Rect rect) {
      final info = adapter.pages[pageNum - 1];
      final targetPx = PdfRenderScheduler.bucketWidth(
        rect.width * dpr * zoomBoost,
        maxWidth: widget.cacheConfig.maxRenderWidth,
      );
      return Positioned.fromRect(
        rect: rect,
        child: PdfPageSurface(
          pageNumber: pageNum,
          pageInfo: info,
          scheduler: scheduler,
          theme: widget.theme,
          colorFilter: colorFilter,
          targetPixelWidth: targetPx,
          tier: zoomBoost > 1.0 ? PdfRenderTier.zoomed : PdfRenderTier.display,
          searchMatches: _controller.searchController.matchesForPage(pageNum),
          activeSearchMatch: _controller.searchController.currentMatch,
          links: _linksCache[pageNum] ?? const [],
          enableLinks: widget.gestureConfig.enableLinks,
          onLinkTap: _handleLinkTap,
          overlayBuilder: widget.pageOverlayBuilder,
          showLoadingIndicator: true,
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (leftRect != null && spread.leftPage != null)
          buildSlot(spread.leftPage!, leftRect),
        if (rightRect != null && spread.rightPage != null)
          buildSlot(spread.rightPage!, rightRect),
      ],
    );
  }

  Widget _buildPageCurlFrame({
    required PaperSpread currentSpread,
    required PaperSpread targetSpread,
    required Rect bookRect,
    required Rect? leftRect,
    required Rect? rightRect,
    required Rect turningRect,
    required ColorFilter? colorFilter,
  }) {
    _releaseFrameImages();
    final turningRight = _lastTurningFromRight;

    ui.Image? staticLeftImg;
    ui.Image? staticRightImg;
    ui.Image? frontImg;
    ui.Image? backImg;
    ui.Image? revealedImg;

    if (_isDoubleSpread) {
      if (turningRight) {
        staticLeftImg = _acquireImage(currentSpread.leftPage);
        frontImg = _acquireImage(currentSpread.rightPage);
        backImg = _acquireImage(targetSpread.leftPage);
        revealedImg = _acquireImage(targetSpread.rightPage);
      } else {
        staticRightImg = _acquireImage(currentSpread.rightPage);
        frontImg = _acquireImage(currentSpread.leftPage);
        backImg = _acquireImage(targetSpread.rightPage);
        revealedImg = _acquireImage(targetSpread.leftPage);
      }
    } else {
      frontImg = _acquireImage(currentSpread.leftPage);
      revealedImg = _acquireImage(targetSpread.leftPage);
    }

    final drag =
        _dragPoint ??
        CurlGeometry.progressToDragPoint(
          sheetRect: turningRect,
          progress: _animProgress,
          isFromRight: turningRight,
          isFromBottom: _dragFromBottom,
        );

    final geometry = CurlGeometry.compute(
      sheetRect: turningRect,
      isFromRight: turningRight,
      isFromBottom: _dragFromBottom,
      rawDrag: drag,
      hingeX: turningRight ? turningRect.left : turningRect.right,
    );

    return RepaintBoundary(
      child: CustomPaint(
        painter: PageCurlPainter(
          geometry: geometry,
          style: widget.theme.flipStyle,
          pagePaperColor: widget.theme.pagePaperColor,
          colorFilter: colorFilter,
          isDoubleSpread: _isDoubleSpread,
          bookRect: bookRect,
          staticLeftRect: turningRight ? leftRect : null,
          staticRightRect: turningRight ? null : rightRect,
          staticLeftImage: staticLeftImg,
          staticRightImage: staticRightImg,
          turningFrontImage: frontImg,
          revealedImage: revealedImg,
          turningBackImage: backImg,
          turningSheetFromRight: turningRight,
        ),
      ),
    );
  }

  Widget _buildBookFlip3DFrame({
    required PaperSpread currentSpread,
    required PaperSpread targetSpread,
    required Rect bookRect,
    required Rect? leftRect,
    required Rect? rightRect,
    required Rect turningRect,
    required ColorFilter? colorFilter,
  }) {
    _releaseFrameImages();
    final turningRight = _lastTurningFromRight;

    ui.Image? staticLeftImg;
    ui.Image? staticRightImg;
    ui.Image? frontImg;
    ui.Image? backImg;
    ui.Image? revealedImg;

    if (_isDoubleSpread) {
      if (turningRight) {
        staticLeftImg = _acquireImage(currentSpread.leftPage);
        frontImg = _acquireImage(currentSpread.rightPage);
        backImg = _acquireImage(targetSpread.leftPage);
        revealedImg = _acquireImage(targetSpread.rightPage);
      } else {
        staticRightImg = _acquireImage(currentSpread.rightPage);
        frontImg = _acquireImage(currentSpread.leftPage);
        backImg = _acquireImage(targetSpread.rightPage);
        revealedImg = _acquireImage(targetSpread.leftPage);
      }
    } else {
      frontImg = _acquireImage(currentSpread.leftPage);
      revealedImg = _acquireImage(targetSpread.leftPage);
      backImg = null;
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: BookFlip3DPainter(
          progress: _animProgress,
          style: widget.theme.flipStyle,
          pagePaperColor: widget.theme.pagePaperColor,
          colorFilter: colorFilter,
          bookRect: bookRect,
          turningFromRight: turningRight,
          isDoubleSpread: _isDoubleSpread,
          staticLeftRect: turningRight ? leftRect : null,
          staticRightRect: turningRight ? null : rightRect,
          staticLeftImage: staticLeftImg,
          staticRightImage: staticRightImg,
          turningSheetRect: turningRect,
          frontImage: frontImg,
          backImage: backImg,
          revealedImage: revealedImg,
        ),
      ),
    );
  }

  Widget _buildSlideFrame({
    required Size viewportSize,
    required PaperSpread currentSpread,
    required PaperSpread targetSpread,
    required Rect? leftRect,
    required Rect? rightRect,
    required PdfDocumentAdapter adapter,
    required PdfRenderScheduler scheduler,
    required ColorFilter? colorFilter,
  }) {
    final t = _animProgress;
    final dirSign = _lastTurningFromRight ? 1.0 : -1.0;
    final isVertical = _controller.scrollAxis == PaperPdfScrollAxis.vertical;
    final travel = isVertical ? viewportSize.height : viewportSize.width;
    final outOffset = isVertical
        ? Offset(0, -dirSign * t * travel)
        : Offset(-dirSign * t * travel, 0);
    final inOffset = isVertical
        ? Offset(0, dirSign * (1.0 - t) * travel)
        : Offset(dirSign * (1.0 - t) * travel, 0);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: outOffset,
            child: Opacity(
              opacity: (1.0 - t * 0.25).clamp(0.0, 1.0),
              child: _buildSpreadWidgets(
                spread: currentSpread,
                leftRect: leftRect,
                rightRect: rightRect,
                adapter: adapter,
                scheduler: scheduler,
                colorFilter: colorFilter,
              ),
            ),
          ),
          Transform.translate(
            offset: inOffset,
            child: _buildSpreadWidgets(
              spread: targetSpread,
              leftRect: leftRect,
              rightRect: rightRect,
              adapter: adapter,
              scheduler: scheduler,
              colorFilter: colorFilter,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFadeFrame({
    required PaperSpread currentSpread,
    required PaperSpread targetSpread,
    required Rect? leftRect,
    required Rect? rightRect,
    required PdfDocumentAdapter adapter,
    required PdfRenderScheduler scheduler,
    required ColorFilter? colorFilter,
  }) {
    final t = _animProgress;
    return Stack(
      fit: StackFit.expand,
      children: [
        Opacity(
          opacity: (1.0 - t).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 1.0 - t * 0.025,
            child: _buildSpreadWidgets(
              spread: currentSpread,
              leftRect: leftRect,
              rightRect: rightRect,
              adapter: adapter,
              scheduler: scheduler,
              colorFilter: colorFilter,
            ),
          ),
        ),
        Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.975 + t * 0.025,
            child: _buildSpreadWidgets(
              spread: targetSpread,
              leftRect: leftRect,
              rightRect: rightRect,
              adapter: adapter,
              scheduler: scheduler,
              colorFilter: colorFilter,
            ),
          ),
        ),
      ],
    );
  }
}
