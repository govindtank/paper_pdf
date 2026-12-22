import 'package:flutter/foundation.dart';

/// Memory and rendering pipeline configuration for `PaperPdfViewer`.
@immutable
class PaperPdfCacheConfig {
  /// Creates a [PaperPdfCacheConfig].
  const PaperPdfCacheConfig({
    this.maxMemoryBytes,
    this.thumbnailWidth = 260,
    this.maxRenderWidth = 2400,
    this.maxConcurrentRenders = 2,
    this.preloadRadius = 2,
    this.zoomRerenderScaleThreshold = 1.35,
  }) : assert(thumbnailWidth >= 64),
       assert(maxRenderWidth >= 256),
       assert(maxConcurrentRenders >= 1),
       assert(preloadRadius >= 0);

  /// Maximum RAM budget (in bytes) for decoded page bitmaps.
  ///
  /// Defaults to `96 MB` on mobile platforms and `192 MB` on desktop/web.
  final int? maxMemoryBytes;

  /// Target pixel width for Tier-1 fast preview thumbnails.
  final int thumbnailWidth;

  /// Upper cap for a single page render width in physical pixels.
  final int maxRenderWidth;

  /// Maximum number of concurrent PDFium render jobs.
  final int maxConcurrentRenders;

  /// Number of neighboring spreads to pre-render on each side of the visible
  /// spread.
  final int preloadRadius;

  /// Zoom scale multiplier above which a sharper zoomed re-render is requested.
  final double zoomRerenderScaleThreshold;

  /// Resolves the effective byte budget for the current platform.
  int get effectiveMaxMemoryBytes {
    if (maxMemoryBytes != null) return maxMemoryBytes!;
    if (kIsWeb) return 128 * 1024 * 1024;
    switch (defaultTargetPlatform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return 192 * 1024 * 1024;
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return 96 * 1024 * 1024;
    }
  }
}

/// Interactive gesture, zoom, mouse, and keyboard settings.
@immutable
class PaperPdfGestureConfig {
  /// Creates a [PaperPdfGestureConfig].
  const PaperPdfGestureConfig({
    this.enableSwipeToTurn = true,
    this.enableTapZones = true,
    this.tapZoneFraction = 0.24,
    this.enableZoom = true,
    this.minZoom = 1.0,
    this.maxZoom = 4.0,
    this.doubleTapZoomScale = 2.25,
    this.enableMouseWheelTurn = true,
    this.mouseWheelDebounce = const Duration(milliseconds: 220),
    this.enableKeyboardShortcuts = true,
    this.enableHaptics = true,
    this.respectReducedMotion = true,
    this.enableLinks = true,
    this.autoDetectLinks = true,
  }) : assert(tapZoneFraction >= 0 && tapZoneFraction < 0.5),
       assert(minZoom >= 0.5 && minZoom <= maxZoom),
       assert(doubleTapZoomScale >= minZoom);

  /// Enables dragging/swiping to turn pages.
  final bool enableSwipeToTurn;

  /// Enables tapping left/right edges to turn pages and center to toggle HUD.
  final bool enableTapZones;

  /// Fractional width of the left and right edge tap zones (`0..0.5`).
  final double tapZoneFraction;

  /// Enables pinch-to-zoom, double-tap zoom, and Ctrl/Cmd + scroll zoom.
  final bool enableZoom;

  /// Minimum allowed zoom scale.
  final double minZoom;

  /// Maximum allowed zoom scale.
  final double maxZoom;

  /// Target zoom factor when double-tapping a resting page.
  final double doubleTapZoomScale;

  /// Allows turning pages with mouse wheel scrolling when not zoomed in.
  final bool enableMouseWheelTurn;

  /// Cooldown between discrete wheel-triggered page turns.
  final Duration mouseWheelDebounce;

  /// Enables Arrow, PageUp/PageDown, Home/End, +/-/0, Ctrl/Cmd+F, Esc keys.
  final bool enableKeyboardShortcuts;

  /// Emits light haptic feedback on corner grab / page turn settle on mobile.
  final bool enableHaptics;

  /// Automatically disables flip animations when
  /// `MediaQuery.disableAnimationsOf(context)` is true.
  final bool respectReducedMotion;

  /// Enables tappable PDF links and internal page destinations.
  final bool enableLinks;

  /// Enables automatic detection of plain-text URLs inside PDF pages.
  final bool autoDetectLinks;
}

/// Configuration for the built-in Material 3 reader controls.
@immutable
class PaperPdfToolbarConfig {
  /// Creates a [PaperPdfToolbarConfig].
  const PaperPdfToolbarConfig({
    this.showTopBar = true,
    this.showBottomBar = true,
    this.showSearch = true,
    this.showOutline = true,
    this.showThumbnails = true,
    this.showBookmarks = true,
    this.showZoomControls = true,
    this.showSettings = true,
    this.showFullscreen = true,
    this.showPageSlider = true,
    this.autoHideDelay = const Duration(seconds: 4),
    this.initiallyVisible = true,
    this.title,
  });

  /// Shows the top navigation bar.
  final bool showTopBar;

  /// Shows the bottom page scrubber bar.
  final bool showBottomBar;

  /// Shows the full-text search button.
  final bool showSearch;

  /// Shows the table-of-contents outline button.
  final bool showOutline;

  /// Shows the collapsible filmstrip thumbnail scrubber toggle.
  final bool showThumbnails;

  /// Shows the bookmark toggle button and bookmark list tab.
  final bool showBookmarks;

  /// Shows zoom in/out/reset controls.
  final bool showZoomControls;

  /// Shows the live customization settings sheet button.
  final bool showSettings;

  /// Shows the fullscreen toggle button.
  final bool showFullscreen;

  /// Shows the interactive page progress slider inside the bottom bar.
  final bool showPageSlider;

  /// Delay before auto-hiding controls after inactivity (`null` disables).
  final Duration? autoHideDelay;

  /// Whether controls start visible when the viewer mounts.
  final bool initiallyVisible;

  /// Optional document title displayed in the top bar.
  final String? title;
}
