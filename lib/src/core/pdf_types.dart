import 'package:flutter/widgets.dart';

/// Page transition animation modes supported by `PaperPdfViewer`.
enum PaperPdfAnimationMode {
  /// Interactive physics-based corner/edge cylinder page curl with shadows,
  /// underside rendering, and spring settle.
  pageCurl,

  /// 3D perspective leaf rotation around the spine with front/back face swap
  /// and ambient lighting ramp.
  bookFlip3D,

  /// Smooth horizontal or vertical slide transition with subtle parallax depth.
  slide,

  /// Editorial cross-fade dissolve with subtle scale settle.
  fade,

  /// Classic continuous scrolling PDF reader supporting mixed page sizes.
  continuousScroll,

  /// Instant page switch with no animation overhead.
  none,
}

/// How pages are arranged inside the viewer viewport.
enum PaperPdfLayoutMode {
  /// Always display one page at a time.
  single,

  /// Display two pages side by side like an open physical book.
  doubleSpread,

  /// Automatically switch between [single] and [doubleSpread] based on the
  /// viewport width breakpoint.
  auto,
}

/// Horizontal reading direction for books, magazines, and manga.
enum PaperPdfReadingDirection {
  /// Left-to-right reading order (Western books, technical PDFs).
  ltr,

  /// Right-to-left reading order (Arabic, Hebrew, Persian, manga).
  rtl,
}

/// How a page fits inside its allotted viewport box.
enum PaperPdfFitMode {
  /// Fit the entire page or spread inside the viewport without clipping.
  contain,

  /// Match the viewport width (best for scrolling or wide reading).
  fitWidth,

  /// Match the viewport height.
  fitHeight,
}

/// Scroll axis used by [PaperPdfAnimationMode.continuousScroll] and
/// [PaperPdfAnimationMode.slide].
enum PaperPdfScrollAxis {
  /// Vertical top-to-bottom progression.
  vertical,

  /// Horizontal progression following [PaperPdfReadingDirection].
  horizontal,
}

/// Built-in visual reading filters applied to PDF pages.
enum PaperPdfColorFilterPreset {
  /// Original PDF colors.
  normal,

  /// Warm sepia paper tone to reduce harsh white glare.
  sepia,

  /// Cozy low-blue-light amber tone for evening reading.
  warmNight,

  /// Smart dark-mode inversion preserving readability in dark rooms.
  darkInvert,

  /// Monochrome grayscale rendering.
  grayscale,

  /// Boosted contrast for legibility.
  highContrast,
}

/// Lifecycle load state of a PDF document inside `PaperPdfViewer`.
enum PaperPdfLoadState {
  /// No source has been loaded yet.
  idle,

  /// Currently opening/downloading the document.
  loading,

  /// Waiting for the user to supply or retry a document password.
  passwordRequired,

  /// Document is open and ready to render pages.
  loaded,

  /// Document failed to load.
  error,
}

/// Represents a corner or edge where an interactive curl gesture begins.
enum PaperCurlCorner {
  /// Top-left corner of the visible sheet.
  topLeft,

  /// Bottom-left corner of the visible sheet.
  bottomLeft,

  /// Top-right corner of the visible sheet.
  topRight,

  /// Bottom-right corner of the visible sheet.
  bottomRight,
}

/// Direction of an active page flip transition.
enum PaperFlipDirection {
  /// Moving forward to the next page or spread.
  forward,

  /// Moving backward to the previous page or spread.
  backward,
}

/// Context passed to a custom [PaperPdfTransitionBuilder].
@immutable
class PaperPdfTransitionContext {
  /// Creates a [PaperPdfTransitionContext].
  const PaperPdfTransitionContext({
    required this.progress,
    required this.direction,
    required this.readingDirection,
    required this.isDragging,
    required this.dragPosition,
    required this.viewportSize,
    required this.currentSpreadWidget,
    required this.targetSpreadWidget,
  });

  /// Normalized transition progress from `0.0` (resting on current) to `1.0`
  /// (completed on target).
  final double progress;

  /// Whether moving forward or backward in reading order.
  final PaperFlipDirection direction;

  /// Active reading direction (LTR or RTL).
  final PaperPdfReadingDirection readingDirection;

  /// Whether the user is actively dragging the transition.
  final bool isDragging;

  /// Active pointer position in viewport coordinates, if dragging.
  final Offset? dragPosition;

  /// Available viewport size.
  final Size viewportSize;

  /// Rendered widget tree for the starting spread.
  final Widget currentSpreadWidget;

  /// Rendered widget tree for the destination spread.
  final Widget targetSpreadWidget;
}

/// Custom builder invoked when developers supply their own page transition.
typedef PaperPdfTransitionBuilder =
    Widget Function(BuildContext context, PaperPdfTransitionContext transition);
