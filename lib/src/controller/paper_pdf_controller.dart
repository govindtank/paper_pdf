import 'package:flutter/foundation.dart';

import '../core/pdf_exceptions.dart';
import '../core/pdf_types.dart';
import '../engine/pdf_page_models.dart';
import 'bookmark_store.dart';
import 'search_controller.dart';

/// Delegate interface attached internally by `PaperPdfViewer` so
/// [PaperPdfController] commands drive the active viewer cleanly.
abstract interface class PaperPdfControllerHost {
  /// Jumps immediately to 1-based [pageNumber].
  void jumpToPage(int pageNumber);

  /// Animates to 1-based [pageNumber].
  void animateToPage(int pageNumber);

  /// Advances to the next page or spread.
  void nextPage();

  /// Returns to the previous page or spread.
  void previousPage();

  /// Sets the zoom factor.
  void setZoom(double scale);

  /// Resets zoom back to `1.0x`.
  void resetZoom();

  /// Retries loading the current PDF source.
  void retry();

  /// Submits a password for an encrypted document.
  void submitPassword(String password);

  /// Toggles fullscreen mode.
  void toggleFullscreen();
}

/// Imperative + reactive controller for `PaperPdfViewer`.
///
/// Works identically with the built-in Material 3 controls or completely custom
/// headless UIs.
class PaperPdfController extends ChangeNotifier {
  /// Creates a [PaperPdfController].
  PaperPdfController({
    PaperPdfAnimationMode initialAnimationMode = PaperPdfAnimationMode.pageCurl,
    PaperPdfLayoutMode initialLayoutMode = PaperPdfLayoutMode.auto,
    PaperPdfReadingDirection initialReadingDirection =
        PaperPdfReadingDirection.ltr,
    PaperPdfFitMode initialFitMode = PaperPdfFitMode.contain,
    PaperPdfScrollAxis initialScrollAxis = PaperPdfScrollAxis.vertical,
    PaperPdfColorFilterPreset initialColorFilter =
        PaperPdfColorFilterPreset.normal,
    bool initialCoverPageSingle = true,
    PaperBookmarkStore? bookmarkStore,
    PaperPdfSearchController? searchController,
  }) : _animationMode = initialAnimationMode,
       _layoutMode = initialLayoutMode,
       _readingDirection = initialReadingDirection,
       _fitMode = initialFitMode,
       _scrollAxis = initialScrollAxis,
       _colorFilterPreset = initialColorFilter,
       _coverPageSingle = initialCoverPageSingle,
       bookmarkStore = bookmarkStore ?? PaperBookmarkStore(),
       _ownsBookmarkStore = bookmarkStore == null,
       searchController = searchController ?? PaperPdfSearchController(),
       _ownsSearchController = searchController == null;

  /// Reactive bookmark store for this viewer.
  final PaperBookmarkStore bookmarkStore;
  final bool _ownsBookmarkStore;

  /// Reactive full-text search controller for this viewer.
  final PaperPdfSearchController searchController;
  final bool _ownsSearchController;

  PaperPdfControllerHost? _host;

  PaperPdfLoadState _loadState = PaperPdfLoadState.idle;
  PaperPdfException? _lastError;
  PaperPdfLoadProgress? _loadProgress;
  int _currentPage = 1;
  int _pageCount = 0;
  List<int> _visiblePages = const [];
  List<PaperPdfOutlineItem> _outline = const [];
  double _zoomScale = 1.0;
  bool _isFlipping = false;
  bool _isFullscreen = false;
  bool _isSearchVisible = false;
  bool _isThumbnailsVisible = false;
  bool _passwordError = false;

  PaperPdfAnimationMode _animationMode;
  PaperPdfLayoutMode _layoutMode;
  PaperPdfReadingDirection _readingDirection;
  PaperPdfFitMode _fitMode;
  PaperPdfScrollAxis _scrollAxis;
  PaperPdfColorFilterPreset _colorFilterPreset;
  bool _coverPageSingle;

  /// Current document load lifecycle state.
  PaperPdfLoadState get loadState => _loadState;

  /// Last load error, if [loadState] is [PaperPdfLoadState.error].
  PaperPdfException? get lastError => _lastError;

  /// Latest download progress while loading a remote PDF.
  PaperPdfLoadProgress? get loadProgress => _loadProgress;

  /// Current 1-based primary page number.
  int get currentPage => _currentPage;

  /// Total number of pages in the loaded document.
  int get pageCount => _pageCount;

  /// Currently visible 1-based page numbers (1 or 2 pages).
  List<int> get visiblePages => _visiblePages;

  /// Document outline / Table of Contents tree.
  List<PaperPdfOutlineItem> get outline => _outline;

  /// Active zoom factor (`1.0` means unzoomed fit).
  double get zoomScale => _zoomScale;

  /// Whether a page flip animation or drag is currently active.
  bool get isFlipping => _isFlipping;

  /// Whether the viewer is in fullscreen mode.
  bool get isFullscreen => _isFullscreen;

  /// Whether the built-in search bar overlay is open.
  bool get isSearchVisible => _isSearchVisible;

  /// Whether the built-in thumbnail strip is open.
  bool get isThumbnailsVisible => _isThumbnailsVisible;

  /// Whether the last submitted PDF password was rejected.
  bool get hasPasswordError => _passwordError;

  /// Active transition animation mode.
  PaperPdfAnimationMode get animationMode => _animationMode;

  /// Active layout mode (single / double spread / auto).
  PaperPdfLayoutMode get layoutMode => _layoutMode;

  /// Active reading direction (LTR or RTL).
  PaperPdfReadingDirection get readingDirection => _readingDirection;

  /// Active page fit mode.
  PaperPdfFitMode get fitMode => _fitMode;

  /// Active axis for `continuousScroll` and `slide` modes.
  PaperPdfScrollAxis get scrollAxis => _scrollAxis;

  /// Active reading color filter preset.
  PaperPdfColorFilterPreset get colorFilterPreset => _colorFilterPreset;

  /// Whether the first page (cover) displays alone in double-spread mode.
  bool get coverPageSingle => _coverPageSingle;

  /// Reading completion fraction from `0.0` to `1.0`.
  double get readingProgress {
    if (_pageCount <= 1) return _pageCount == 1 ? 1.0 : 0.0;
    return ((_currentPage - 1) / (_pageCount - 1)).clamp(0.0, 1.0);
  }

  /// Whether navigation can move forward.
  bool get canGoNext => _pageCount > 0 && !_visiblePages.contains(_pageCount);

  /// Whether navigation can move backward.
  bool get canGoPrevious => _pageCount > 0 && !_visiblePages.contains(1);

  /// Attaches a viewer host (called internally by `PaperPdfViewer`).
  @internal
  void attachHost(PaperPdfControllerHost host) {
    _host = host;
  }

  /// Detaches a viewer host (called internally by `PaperPdfViewer`).
  @internal
  void detachHost(PaperPdfControllerHost host) {
    if (identical(_host, host)) {
      _host = null;
    }
  }

  /// Internal state update helper invoked by `PaperPdfViewer`.
  @internal
  void updateState({
    PaperPdfLoadState? loadState,
    PaperPdfException? lastError,
    bool clearError = false,
    PaperPdfLoadProgress? loadProgress,
    bool clearProgress = false,
    int? currentPage,
    int? pageCount,
    List<int>? visiblePages,
    List<PaperPdfOutlineItem>? outline,
    double? zoomScale,
    bool? isFlipping,
    bool? isFullscreen,
    bool? passwordError,
  }) {
    var changed = false;
    if (loadState != null && loadState != _loadState) {
      _loadState = loadState;
      changed = true;
    }
    if (clearError && _lastError != null) {
      _lastError = null;
      changed = true;
    } else if (lastError != null && lastError != _lastError) {
      _lastError = lastError;
      changed = true;
    }
    if (clearProgress && _loadProgress != null) {
      _loadProgress = null;
      changed = true;
    } else if (loadProgress != null) {
      _loadProgress = loadProgress;
      changed = true;
    }
    if (currentPage != null && currentPage != _currentPage) {
      _currentPage = currentPage;
      changed = true;
    }
    if (pageCount != null && pageCount != _pageCount) {
      _pageCount = pageCount;
      changed = true;
    }
    if (visiblePages != null && !listEquals(visiblePages, _visiblePages)) {
      _visiblePages = List<int>.unmodifiable(visiblePages);
      changed = true;
    }
    if (outline != null && !identical(outline, _outline)) {
      _outline = List<PaperPdfOutlineItem>.unmodifiable(outline);
      changed = true;
    }
    if (zoomScale != null && (zoomScale - _zoomScale).abs() > 0.001) {
      _zoomScale = zoomScale;
      changed = true;
    }
    if (isFlipping != null && isFlipping != _isFlipping) {
      _isFlipping = isFlipping;
      changed = true;
    }
    if (isFullscreen != null && isFullscreen != _isFullscreen) {
      _isFullscreen = isFullscreen;
      changed = true;
    }
    if (passwordError != null && passwordError != _passwordError) {
      _passwordError = passwordError;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Jumps immediately to 1-based [pageNumber].
  void jumpToPage(int pageNumber) => _host?.jumpToPage(pageNumber);

  /// Animates to 1-based [pageNumber] using the active transition mode.
  void animateToPage(int pageNumber) => _host?.animateToPage(pageNumber);

  /// Advances to the next page or spread.
  void nextPage() => _host?.nextPage();

  /// Returns to the previous page or spread.
  void previousPage() => _host?.previousPage();

  /// Sets the zoom factor.
  void setZoom(double scale) => _host?.setZoom(scale);

  /// Resets zoom back to `1.0x`.
  void resetZoom() => _host?.resetZoom();

  /// Retries loading the current PDF source after an error.
  void retry() => _host?.retry();

  /// Submits a password for an encrypted document.
  void submitPassword(String password) => _host?.submitPassword(password);

  /// Toggles fullscreen mode.
  void toggleFullscreen() => _host?.toggleFullscreen();

  /// Switches the active transition mode at runtime.
  void setAnimationMode(PaperPdfAnimationMode mode) {
    if (_animationMode == mode) return;
    _animationMode = mode;
    notifyListeners();
  }

  /// Switches layout mode (`single`, `doubleSpread`, `auto`) at runtime.
  void setLayoutMode(PaperPdfLayoutMode mode) {
    if (_layoutMode == mode) return;
    _layoutMode = mode;
    notifyListeners();
  }

  /// Switches reading direction (`ltr` / `rtl`) at runtime.
  void setReadingDirection(PaperPdfReadingDirection direction) {
    if (_readingDirection == direction) return;
    _readingDirection = direction;
    notifyListeners();
  }

  /// Switches page fit mode at runtime.
  void setFitMode(PaperPdfFitMode mode) {
    if (_fitMode == mode) return;
    _fitMode = mode;
    notifyListeners();
  }

  /// Switches scroll axis for `continuousScroll` / `slide`.
  void setScrollAxis(PaperPdfScrollAxis axis) {
    if (_scrollAxis == axis) return;
    _scrollAxis = axis;
    notifyListeners();
  }

  /// Switches the built-in reading color filter preset at runtime.
  void setColorFilterPreset(PaperPdfColorFilterPreset preset) {
    if (_colorFilterPreset == preset) return;
    _colorFilterPreset = preset;
    notifyListeners();
  }

  /// Toggles whether the front cover renders solo in double-spread mode.
  void setCoverPageSingle(bool value) {
    if (_coverPageSingle == value) return;
    _coverPageSingle = value;
    notifyListeners();
  }

  /// Shows or hides the built-in search overlay.
  void setSearchVisible(bool visible) {
    if (_isSearchVisible == visible) return;
    _isSearchVisible = visible;
    notifyListeners();
  }

  /// Shows or hides the built-in filmstrip thumbnail scrubber.
  void setThumbnailsVisible(bool visible) {
    if (_isThumbnailsVisible == visible) return;
    _isThumbnailsVisible = visible;
    notifyListeners();
  }

  /// Toggles bookmark state on [currentPage] and returns the new state.
  bool toggleCurrentPageBookmark() => bookmarkStore.toggle(_currentPage);

  @override
  void dispose() {
    if (_ownsBookmarkStore) {
      bookmarkStore.dispose();
    }
    if (_ownsSearchController) {
      searchController.dispose();
    }
    super.dispose();
  }
}
