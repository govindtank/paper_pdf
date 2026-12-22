import 'dart:ui';

import 'package:meta/meta.dart';

/// Metadata for a single PDF page (1-based page number).
@immutable
class PaperPdfPageInfo {
  /// Creates a [PaperPdfPageInfo].
  const PaperPdfPageInfo({
    required this.pageNumber,
    required this.width,
    required this.height,
    this.rotationDegrees = 0,
  });

  /// 1-based page number.
  final int pageNumber;

  /// Effective rotated width in PDF points (1/72 inch).
  final double width;

  /// Effective rotated height in PDF points (1/72 inch).
  final double height;

  /// Page rotation in degrees (`0`, `90`, `180`, `270`).
  final int rotationDegrees;

  /// Aspect ratio (`width / height`), safeguarded against zero/invalid heights.
  double get aspectRatio {
    if (height <= 0 || width <= 0) return 0.707; // A-series fallback
    return width / height;
  }

  /// Whether this page is oriented landscape.
  bool get isLandscape => width > height;
}

/// Hierarchical Table of Contents node parsed from PDF outline bookmarks.
@immutable
class PaperPdfOutlineItem {
  /// Creates a [PaperPdfOutlineItem].
  const PaperPdfOutlineItem({
    required this.title,
    this.pageNumber,
    this.children = const [],
  });

  /// Display title of the bookmark.
  final String title;

  /// 1-based destination page number, if available.
  final int? pageNumber;

  /// Nested child outline entries.
  final List<PaperPdfOutlineItem> children;
}

/// Interactive link overlay region defined inside a PDF page.
///
/// All rectangles are expressed in **normalized top-left page coordinates**
/// (`0.0..1.0`) so hit-testing works identically across any zoom level or size.
@immutable
class PaperPdfLink {
  /// Creates a [PaperPdfLink].
  const PaperPdfLink({
    required this.pageNumber,
    required this.normalizedRects,
    this.url,
    this.destinationPageNumber,
  });

  /// 1-based source page containing the link.
  final int pageNumber;

  /// One or more normalized hit-test rects in `[0..1]` page space.
  final List<Rect> normalizedRects;

  /// External URL target, if this is a web/URI link.
  final Uri? url;

  /// Internal 1-based destination page number, if this is an internal jump.
  final int? destinationPageNumber;

  /// Whether this link navigates inside the same PDF document.
  bool get isInternal => destinationPageNumber != null;

  /// Whether this link opens an external URI.
  bool get isExternal => url != null;
}

/// Single full-text search hit inside a PDF document.
@immutable
class PaperPdfSearchMatch {
  /// Creates a [PaperPdfSearchMatch].
  const PaperPdfSearchMatch({
    required this.pageNumber,
    required this.startIndex,
    required this.endIndex,
    required this.snippet,
    required this.normalizedRects,
  });

  /// 1-based page number containing the match.
  final int pageNumber;

  /// Start character index within the page text.
  final int startIndex;

  /// Exclusive end character index within the page text.
  final int endIndex;

  /// Short surrounding text snippet for result previews.
  final String snippet;

  /// Bounding boxes of the matched characters in normalized `[0..1]` top-left
  /// page coordinates.
  final List<Rect> normalizedRects;
}

/// Cancellation handle passed to [PdfDocumentAdapter.renderPage].
class PaperRenderToken {
  /// Creates a [PaperRenderToken].
  PaperRenderToken();

  bool _isCanceled = false;
  void Function()? _onCancel;

  /// Whether cancellation has been requested.
  bool get isCanceled => _isCanceled;

  /// Attaches a native/adapter cancellation callback.
  void onCancel(void Function() callback) {
    if (_isCanceled) {
      callback();
    } else {
      _onCancel = callback;
    }
  }

  /// Cancels the associated render job.
  void cancel() {
    if (_isCanceled) return;
    _isCanceled = true;
    final cb = _onCancel;
    _onCancel = null;
    cb?.call();
  }
}

/// Download progress update for remote PDF documents.
@immutable
class PaperPdfLoadProgress {
  /// Creates a [PaperPdfLoadProgress].
  const PaperPdfLoadProgress({required this.receivedBytes, this.totalBytes});

  /// Bytes downloaded so far.
  final int receivedBytes;

  /// Total expected bytes, or `null` if unknown.
  final int? totalBytes;

  /// Fractional progress (`0..1`), or `null` when [totalBytes] is unknown.
  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }
}
