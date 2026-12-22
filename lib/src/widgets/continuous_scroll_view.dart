import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/pdf_theme.dart';
import '../core/pdf_types.dart';
import '../engine/pdf_page_cache.dart';
import '../engine/pdf_page_models.dart';
import '../engine/render_scheduler.dart';
import 'pdf_page_surface.dart';

/// Seamless vertical or horizontal continuous scrolling PDF reader mode that
/// preserves mixed page sizes and tracks the active visible page smoothly.
class ContinuousPdfScrollView extends StatefulWidget {
  /// Creates a [ContinuousPdfScrollView].
  const ContinuousPdfScrollView({
    super.key,
    required this.pages,
    required this.scheduler,
    required this.theme,
    required this.colorFilter,
    required this.axis,
    required this.readingDirection,
    required this.fitMode,
    required this.initialPage,
    required this.onCurrentPageChanged,
    required this.searchMatchesForPage,
    required this.activeSearchMatch,
    required this.linksForPage,
    required this.enableLinks,
    required this.onLinkTap,
    this.overlayBuilder,
    this.onTapCenter,
    this.pageSpacing = 14.0,
    this.zoomScale = 1.0,
  });

  /// Metadata for all pages.
  final List<PaperPdfPageInfo> pages;

  /// Priority render scheduler.
  final PdfRenderScheduler scheduler;

  /// Active visual theme.
  final PaperPdfTheme theme;

  /// Resolved reading color filter.
  final ColorFilter? colorFilter;

  /// Vertical or horizontal axis.
  final PaperPdfScrollAxis axis;

  /// Reading direction (mirrors horizontal continuous mode for RTL).
  final PaperPdfReadingDirection readingDirection;

  /// Fit mode for sizing individual pages.
  final PaperPdfFitMode fitMode;

  /// Initial 1-based page to jump to on mount.
  final int initialPage;

  /// Called as the user scrolls past page midpoints.
  final ValueChanged<int> onCurrentPageChanged;

  /// Lookup callback for search matches on a given 1-based page.
  final List<PaperPdfSearchMatch> Function(int pageNumber) searchMatchesForPage;

  /// Currently focused search hit.
  final PaperPdfSearchMatch? activeSearchMatch;

  /// Lookup callback for links on a given 1-based page.
  final List<PaperPdfLink> Function(int pageNumber) linksForPage;

  /// Whether PDF links are interactive.
  final bool enableLinks;

  /// Link tap callback.
  final void Function(PaperPdfLink link)? onLinkTap;

  /// Optional per-page overlay builder.
  final Widget Function(BuildContext context, int pageNumber, Size size)?
  overlayBuilder;

  /// Optional center tap callback (used to toggle HUD controls).
  final VoidCallback? onTapCenter;

  /// Gap in logical pixels between consecutive pages.
  final double pageSpacing;

  /// Current zoom multiplier applied to render targets.
  final double zoomScale;

  @override
  State<ContinuousPdfScrollView> createState() =>
      ContinuousPdfScrollViewState();
}

/// State exposed internally so `PaperPdfViewer` can scroll imperatively.
class ContinuousPdfScrollViewState extends State<ContinuousPdfScrollView> {
  final ScrollController _scrollController = ScrollController();
  List<double> _extents = const [];
  List<double> _offsets = const [];
  double _lastViewportCross = 0;
  double _lastViewportMain = 0;
  int _reportedPage = 1;
  bool _didInitialJump = false;

  @override
  void initState() {
    super.initState();
    _reportedPage = widget.initialPage;
    _scrollController.addListener(_onScroll);
  }

  /// Scrolls immediately to 1-based [pageNumber].
  void jumpToPage(int pageNumber) {
    if (!_scrollController.hasClients || _offsets.isEmpty) return;
    final idx = (pageNumber - 1).clamp(0, _offsets.length - 1);
    final target = _offsets[idx].clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.jumpTo(target);
  }

  /// Smoothly animates to 1-based [pageNumber].
  Future<void> animateToPage(int pageNumber) async {
    if (!_scrollController.hasClients || _offsets.isEmpty) return;
    final idx = (pageNumber - 1).clamp(0, _offsets.length - 1);
    final target = _offsets[idx].clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    await _scrollController.animateTo(
      target,
      duration: widget.theme.flipStyle.duration,
      curve: widget.theme.flipStyle.snapCurve,
    );
  }

  void _recomputeExtents(double crossAxis, double mainAxis) {
    final extents = <double>[];
    final offsets = <double>[];
    var cursor = 0.0;
    final pad = widget.axis == PaperPdfScrollAxis.vertical
        ? widget.theme.pagePadding.vertical
        : widget.theme.pagePadding.horizontal;
    final usableCross = math.max(120.0, crossAxis);

    for (final page in widget.pages) {
      offsets.add(cursor);
      final double extent;
      if (widget.axis == PaperPdfScrollAxis.vertical) {
        final w = widget.fitMode == PaperPdfFitMode.fitHeight
            ? math.min(usableCross, mainAxis * page.aspectRatio)
            : usableCross;
        extent = (w / page.aspectRatio).clamp(80.0, 4000.0);
      } else {
        final h = widget.fitMode == PaperPdfFitMode.fitWidth
            ? math.min(usableCross, mainAxis / page.aspectRatio)
            : usableCross;
        extent = (h * page.aspectRatio).clamp(80.0, 4000.0);
      }
      extents.add(extent);
      cursor += extent + widget.pageSpacing;
    }

    _extents = extents;
    _offsets = offsets;
    _lastViewportCross = crossAxis;
    _lastViewportMain = mainAxis + pad;
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _offsets.isEmpty) return;
    final viewportCenter =
        _scrollController.offset +
        _scrollController.position.viewportDimension * 0.4;
    var found = 1;
    for (var i = 0; i < _offsets.length; i++) {
      final start = _offsets[i];
      final end = start + _extents[i] + widget.pageSpacing;
      if (viewportCenter >= start && viewportCenter < end) {
        found = i + 1;
        break;
      }
      if (viewportCenter >= end) {
        found = i + 1;
      }
    }
    if (found != _reportedPage) {
      _reportedPage = found;
      widget.onCurrentPageChanged(found);
      final keep = <int>{
        for (var p = found - 3; p <= found + 3; p++)
          if (p >= 1 && p <= widget.pages.length) p,
      };
      widget.scheduler.cancelOutside(keep);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isVertical = widget.axis == PaperPdfScrollAxis.vertical;
    final isRtl = widget.readingDirection == PaperPdfReadingDirection.rtl;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossMax = isVertical
            ? constraints.maxWidth - widget.theme.pagePadding.horizontal
            : constraints.maxHeight - widget.theme.pagePadding.vertical;
        final mainMax = isVertical
            ? constraints.maxHeight - widget.theme.pagePadding.vertical
            : constraints.maxWidth - widget.theme.pagePadding.horizontal;

        if ((crossMax - _lastViewportCross).abs() > 1 ||
            (mainMax - _lastViewportMain).abs() > 1 ||
            _extents.length != widget.pages.length) {
          _recomputeExtents(crossMax, mainMax);
        }

        if (!_didInitialJump && widget.initialPage > 1) {
          _didInitialJump = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) jumpToPage(widget.initialPage);
          });
        }

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.onTapCenter,
          child: ListView.builder(
            controller: _scrollController,
            scrollDirection: isVertical ? Axis.vertical : Axis.horizontal,
            reverse: !isVertical && isRtl,
            padding: widget.theme.pagePadding,
            scrollCacheExtent: ScrollCacheExtent.pixels(mainMax * 1.5),
            itemCount: widget.pages.length,
            itemBuilder: (context, index) {
              final info = widget.pages[index];
              final mainExtent = _extents[index];
              final pageWidth = isVertical
                  ? (mainExtent * info.aspectRatio)
                  : mainExtent;
              final pageHeight = isVertical
                  ? mainExtent
                  : (mainExtent / info.aspectRatio);
              final targetPx = PdfRenderScheduler.bucketWidth(
                pageWidth * dpr * widget.zoomScale.clamp(1.0, 2.5),
              );

              return Padding(
                padding: EdgeInsets.only(
                  bottom: isVertical && index < widget.pages.length - 1
                      ? widget.pageSpacing
                      : 0,
                  right:
                      !isVertical && !isRtl && index < widget.pages.length - 1
                      ? widget.pageSpacing
                      : 0,
                  left: !isVertical && isRtl && index < widget.pages.length - 1
                      ? widget.pageSpacing
                      : 0,
                ),
                child: Center(
                  child: Container(
                    width: pageWidth,
                    height: pageHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        widget.theme.flipStyle.pageCornerRadius,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.theme.pageShadowColor,
                          blurRadius: widget.theme.pageElevation * 0.75,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: PdfPageSurface(
                      pageNumber: info.pageNumber,
                      pageInfo: info,
                      scheduler: widget.scheduler,
                      theme: widget.theme,
                      colorFilter: widget.colorFilter,
                      targetPixelWidth: targetPx,
                      tier: widget.zoomScale > 1.35
                          ? PdfRenderTier.zoomed
                          : PdfRenderTier.display,
                      priority: (info.pageNumber - _reportedPage).abs() <= 1
                          ? PdfRenderPriority.visible
                          : PdfRenderPriority.adjacent,
                      searchMatches: widget.searchMatchesForPage(
                        info.pageNumber,
                      ),
                      activeSearchMatch: widget.activeSearchMatch,
                      links: widget.linksForPage(info.pageNumber),
                      enableLinks: widget.enableLinks,
                      onLinkTap: widget.onLinkTap,
                      overlayBuilder: widget.overlayBuilder,
                      showLoadingIndicator: true,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
