import 'dart:ui';

import '../core/pdf_types.dart';
import '../engine/pdf_page_models.dart';

/// Describes a single resting view (either 1 page or a 2-page book spread).
class PaperSpread {
  /// Creates a [PaperSpread].
  const PaperSpread({
    required this.index,
    this.leftPage,
    this.rightPage,
    required this.isDoubleLayout,
  });

  /// Zero-based spread index inside [SpreadCalculator.spreads].
  final int index;

  /// 1-based page number painted on the left side, if any.
  final int? leftPage;

  /// 1-based page number painted on the right side, if any.
  final int? rightPage;

  /// Whether this spread belongs to a double-page book layout.
  final bool isDoubleLayout;

  /// All non-null 1-based page numbers in this spread.
  List<int> get pages => <int>[
    if (leftPage != null) leftPage!,
    if (rightPage != null) rightPage!,
  ];

  /// The primary (first in reading order) 1-based page number for this spread.
  int primaryPage(PaperPdfReadingDirection direction) {
    if (!isDoubleLayout) return leftPage ?? rightPage ?? 1;
    return direction == PaperPdfReadingDirection.ltr
        ? (leftPage ?? rightPage ?? 1)
        : (rightPage ?? leftPage ?? 1);
  }

  /// Whether [pageNumber] (1-based) is displayed inside this spread.
  bool containsPage(int pageNumber) =>
      leftPage == pageNumber || rightPage == pageNumber;

  /// Computes the display rect for each slot inside [availableSize].
  ///
  /// Handles mixed aspect ratios (portrait + landscape spreads) gracefully.
  ({Rect? leftRect, Rect? rightRect, Rect bookRect}) computeSlotRects({
    required Size availableSize,
    required List<PaperPdfPageInfo> pageInfos,
    required PaperPdfFitMode fitMode,
    double gutterGap = 0.0,
  }) {
    if (availableSize.isEmpty || pageInfos.isEmpty) {
      return (leftRect: null, rightRect: null, bookRect: Rect.zero);
    }

    double ratioOf(int? pageNum) {
      if (pageNum == null || pageNum < 1 || pageNum > pageInfos.length) {
        return 0.707;
      }
      return pageInfos[pageNum - 1].aspectRatio;
    }

    if (!isDoubleLayout) {
      final pageNum = leftPage ?? rightPage ?? 1;
      final ratio = ratioOf(pageNum);
      final rect = _fitAspectRect(availableSize, ratio, fitMode);
      return (leftRect: rect, rightRect: null, bookRect: rect);
    }

    // In double-spread mode, normalize both halves to the same height while
    // preserving each page's individual aspect ratio.
    final fallbackRatio = leftPage != null
        ? ratioOf(leftPage)
        : ratioOf(rightPage);
    final leftRatio = leftPage != null ? ratioOf(leftPage) : fallbackRatio;
    final rightRatio = rightPage != null ? ratioOf(rightPage) : fallbackRatio;
    final totalRatio = leftRatio + rightRatio;

    final gap = gutterGap.clamp(0.0, availableSize.width * 0.1);
    final innerAvailable = Size(
      (availableSize.width - gap).clamp(1.0, double.infinity),
      availableSize.height,
    );
    final contentSize = _fitAspectSize(innerAvailable, totalRatio, fitMode);
    final pageHeight = contentSize.height;
    final leftWidth = pageHeight * leftRatio;
    final rightWidth = pageHeight * rightRatio;
    final bookWidth = leftWidth + gap + rightWidth;

    final originX = (availableSize.width - bookWidth) / 2;
    final originY = (availableSize.height - pageHeight) / 2;

    final lRect = leftPage == null
        ? null
        : Rect.fromLTWH(originX, originY, leftWidth, pageHeight);
    final rRect = rightPage == null
        ? null
        : Rect.fromLTWH(
            originX + leftWidth + gap,
            originY,
            rightWidth,
            pageHeight,
          );
    final bookRect = Rect.fromLTWH(originX, originY, bookWidth, pageHeight);
    return (leftRect: lRect, rightRect: rRect, bookRect: bookRect);
  }

  static Rect _fitAspectRect(
    Size available,
    double ratio,
    PaperPdfFitMode fitMode,
  ) {
    final size = _fitAspectSize(available, ratio, fitMode);
    return Rect.fromLTWH(
      (available.width - size.width) / 2,
      (available.height - size.height) / 2,
      size.width,
      size.height,
    );
  }

  static Size _fitAspectSize(
    Size available,
    double ratio,
    PaperPdfFitMode fitMode,
  ) {
    final safeRatio = ratio <= 0 ? 0.707 : ratio;
    switch (fitMode) {
      case PaperPdfFitMode.fitWidth:
        final w = available.width;
        return Size(w, w / safeRatio);
      case PaperPdfFitMode.fitHeight:
        final h = available.height;
        return Size(h * safeRatio, h);
      case PaperPdfFitMode.contain:
        final availRatio = available.width / available.height;
        if (safeRatio > availRatio) {
          return Size(available.width, available.width / safeRatio);
        }
        return Size(available.height * safeRatio, available.height);
    }
  }
}

/// Computes single-page and double-page spreads honoring `coverPageSingle` and
/// LTR/RTL reading directions.
class SpreadCalculator {
  /// Creates a [SpreadCalculator].
  SpreadCalculator({
    required this.pageCount,
    required this.isDoubleSpread,
    required this.readingDirection,
    this.coverPageSingle = true,
  }) : spreads = _buildSpreads(
         pageCount: pageCount,
         isDoubleSpread: isDoubleSpread,
         readingDirection: readingDirection,
         coverPageSingle: coverPageSingle,
       );

  /// Total number of pages in the document.
  final int pageCount;

  /// Whether spreads contain up to two pages side by side.
  final bool isDoubleSpread;

  /// Reading direction (`ltr` or `rtl`).
  final PaperPdfReadingDirection readingDirection;

  /// Keeps the front cover (page 1) and dangling back cover solo.
  final bool coverPageSingle;

  /// Computed ordered list of spreads.
  final List<PaperSpread> spreads;

  /// Total number of spreads.
  int get spreadCount => spreads.length;

  /// Resolves whether a given [viewportWidth] should render as a double spread.
  static bool resolveDoubleSpread({
    required PaperPdfLayoutMode layoutMode,
    required double viewportWidth,
    required double breakpoint,
  }) {
    return switch (layoutMode) {
      PaperPdfLayoutMode.single => false,
      PaperPdfLayoutMode.doubleSpread => true,
      PaperPdfLayoutMode.auto => viewportWidth >= breakpoint,
    };
  }

  /// Returns the zero-based spread index containing 1-based [pageNumber].
  int spreadIndexForPage(int pageNumber) {
    if (spreads.isEmpty) return 0;
    final clamped = pageNumber.clamp(1, pageCount > 0 ? pageCount : 1);
    for (var i = 0; i < spreads.length; i++) {
      if (spreads[i].containsPage(clamped)) return i;
    }
    return 0;
  }

  /// Returns the [PaperSpread] at [index], clamped safely into bounds.
  PaperSpread spreadAt(int index) {
    if (spreads.isEmpty) {
      return const PaperSpread(index: 0, isDoubleLayout: false);
    }
    return spreads[index.clamp(0, spreads.length - 1)];
  }

  static List<PaperSpread> _buildSpreads({
    required int pageCount,
    required bool isDoubleSpread,
    required PaperPdfReadingDirection readingDirection,
    required bool coverPageSingle,
  }) {
    if (pageCount <= 0) return const [];

    final result = <PaperSpread>[];
    if (!isDoubleSpread) {
      for (var p = 1; p <= pageCount; p++) {
        result.add(
          PaperSpread(index: result.length, leftPage: p, isDoubleLayout: false),
        );
      }
      return List<PaperSpread>.unmodifiable(result);
    }

    var cursor = 1;
    final isRtl = readingDirection == PaperPdfReadingDirection.rtl;

    if (coverPageSingle) {
      // Front cover sits on the right in LTR and on the left in RTL.
      result.add(
        PaperSpread(
          index: 0,
          leftPage: isRtl ? 1 : null,
          rightPage: isRtl ? null : 1,
          isDoubleLayout: true,
        ),
      );
      cursor = 2;
    }

    while (cursor <= pageCount) {
      final first = cursor;
      final second = cursor + 1 <= pageCount ? cursor + 1 : null;
      result.add(
        PaperSpread(
          index: result.length,
          leftPage: isRtl ? second : first,
          rightPage: isRtl ? first : second,
          isDoubleLayout: true,
        ),
      );
      cursor += 2;
    }

    return List<PaperSpread>.unmodifiable(result);
  }
}
