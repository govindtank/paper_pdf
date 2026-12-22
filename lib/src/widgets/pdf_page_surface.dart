import 'dart:async';

import 'package:flutter/material.dart';

import '../core/pdf_theme.dart';
import '../engine/pdf_page_cache.dart';
import '../engine/pdf_page_models.dart';
import '../engine/render_scheduler.dart';

/// Displays a single PDF page with dual-tier progressive rendering, safe
/// ref-counted [ui.Image] retention, color filter, search match highlights,
/// clickable links, and custom overlay builder.
class PdfPageSurface extends StatefulWidget {
  /// Creates a [PdfPageSurface].
  const PdfPageSurface({
    super.key,
    required this.pageNumber,
    required this.pageInfo,
    required this.scheduler,
    required this.theme,
    required this.colorFilter,
    this.targetPixelWidth,
    this.priority = PdfRenderPriority.visible,
    this.tier = PdfRenderTier.display,
    this.searchMatches = const [],
    this.activeSearchMatch,
    this.links = const [],
    this.enableLinks = true,
    this.onLinkTap,
    this.overlayBuilder,
    this.showLoadingIndicator = false,
  });

  /// 1-based page number to display.
  final int pageNumber;

  /// Intrinsic PDF page metadata.
  final PaperPdfPageInfo pageInfo;

  /// Priority render scheduler.
  final PdfRenderScheduler scheduler;

  /// Active visual theme.
  final PaperPdfTheme theme;

  /// Resolved color filter applied to the PDF bitmap.
  final ColorFilter? colorFilter;

  /// Optional explicit render width in physical pixels.
  final int? targetPixelWidth;

  /// Scheduler priority.
  final int priority;

  /// Render tier (`thumbnail`, `display`, or `zoomed`).
  final PdfRenderTier tier;

  /// Search hits belonging to this page.
  final List<PaperPdfSearchMatch> searchMatches;

  /// Currently focused search hit (if it belongs to this page).
  final PaperPdfSearchMatch? activeSearchMatch;

  /// Interactive links detected on this page.
  final List<PaperPdfLink> links;

  /// Whether links respond to taps.
  final bool enableLinks;

  /// Handler invoked when a link is tapped.
  final void Function(PaperPdfLink link)? onLinkTap;

  /// Optional custom widget overlay stacked on top of the page.
  final Widget Function(BuildContext context, int pageNumber, Size size)?
  overlayBuilder;

  /// Whether to show a subtle spinner when no image tier is ready yet.
  final bool showLoadingIndicator;

  @override
  State<PdfPageSurface> createState() => _PdfPageSurfaceState();
}

class _PdfPageSurfaceState extends State<PdfPageSurface> {
  CachedPageImage? _retained;
  int? _lastRequestedWidth;

  @override
  void initState() {
    super.initState();
    widget.scheduler.addListener(_onSchedulerTick);
    _acquireBestAvailable();
  }

  @override
  void didUpdateWidget(covariant PdfPageSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scheduler, widget.scheduler)) {
      oldWidget.scheduler.removeListener(_onSchedulerTick);
      widget.scheduler.addListener(_onSchedulerTick);
    }
    if (oldWidget.pageNumber != widget.pageNumber ||
        oldWidget.tier != widget.tier ||
        oldWidget.targetPixelWidth != widget.targetPixelWidth) {
      _lastRequestedWidth = null;
      _acquireBestAvailable();
      _scheduleRender();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleRender();
  }

  void _onSchedulerTick() {
    if (!mounted) return;
    _acquireBestAvailable();
  }

  void _acquireBestAvailable() {
    final best = widget.scheduler.cache.getBestForPage(widget.pageNumber);
    if (identical(best, _retained)) return;
    final previous = _retained;
    if (best != null) {
      best.retain();
    }
    _retained = best;
    previous?.release();
    if (mounted) setState(() {});
  }

  void _scheduleRender() {
    final width = widget.targetPixelWidth ?? 768;
    if (_lastRequestedWidth == width) return;
    _lastRequestedWidth = width;

    // Fast Tier-1 preview when we have nothing yet.
    if (_retained == null && widget.tier != PdfRenderTier.thumbnail) {
      unawaited(
        widget.scheduler.request(
          pageNumber: widget.pageNumber,
          targetWidth: 260,
          tier: PdfRenderTier.thumbnail,
          priority: PdfRenderPriority.visibleThumbnail,
          backgroundColor: widget.theme.pagePaperColor,
        ),
      );
    }

    unawaited(
      widget.scheduler.request(
        pageNumber: widget.pageNumber,
        targetWidth: width,
        tier: widget.tier,
        priority: widget.priority,
        backgroundColor: widget.theme.pagePaperColor,
      ),
    );
  }

  @override
  void dispose() {
    widget.scheduler.removeListener(_onSchedulerTick);
    _retained?.release();
    _retained = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(
      widget.theme.flipStyle.pageCornerRadius,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        if (widget.targetPixelWidth == null &&
            size.width.isFinite &&
            size.width > 0) {
          final desired = PdfRenderScheduler.bucketWidth(size.width * dpr);
          if (_lastRequestedWidth != desired) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _lastRequestedWidth = desired;
              unawaited(
                widget.scheduler.request(
                  pageNumber: widget.pageNumber,
                  targetWidth: desired,
                  tier: widget.tier,
                  priority: widget.priority,
                  backgroundColor: widget.theme.pagePaperColor,
                ),
              );
            });
          }
        }

        return ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            color: widget.theme.pagePaperColor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_retained != null && _retained!.isValid)
                  RawImage(
                    image: _retained!.image,
                    fit: BoxFit.fill,
                  )._withColorFilter(widget.colorFilter)
                else if (widget.showLoadingIndicator)
                  const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (widget.searchMatches.isNotEmpty)
                  CustomPaint(
                    painter: _SearchHighlightPainter(
                      matches: widget.searchMatches,
                      activeMatch: widget.activeSearchMatch,
                      matchColor: widget.theme.searchMatchColor,
                      activeColor: widget.theme.activeSearchMatchColor,
                    ),
                  ),
                if (widget.enableLinks && widget.links.isNotEmpty)
                  ..._buildLinkHitTargets(size),
                if (widget.overlayBuilder != null)
                  widget.overlayBuilder!(context, widget.pageNumber, size),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildLinkHitTargets(Size size) {
    final children = <Widget>[];
    for (final link in widget.links) {
      for (final norm in link.normalizedRects) {
        final rect = Rect.fromLTRB(
          norm.left * size.width,
          norm.top * size.height,
          norm.right * size.width,
          norm.bottom * size.height,
        );
        if (rect.width < 1 || rect.height < 1) continue;
        children.add(
          Positioned.fromRect(
            rect: rect,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onLinkTap?.call(link),
                child: Semantics(
                  link: true,
                  label: link.isInternal
                      ? 'Go to page ${link.destinationPageNumber}'
                      : 'Open link ${link.url}',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: widget.theme.linkHighlightColor.withValues(
                        alpha: 0.08,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
    }
    return children;
  }
}

extension on Widget {
  Widget _withColorFilter(ColorFilter? filter) {
    if (filter == null) return this;
    return ColorFiltered(colorFilter: filter, child: this);
  }
}

class _SearchHighlightPainter extends CustomPainter {
  _SearchHighlightPainter({
    required this.matches,
    required this.activeMatch,
    required this.matchColor,
    required this.activeColor,
  });

  final List<PaperPdfSearchMatch> matches;
  final PaperPdfSearchMatch? activeMatch;
  final Color matchColor;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final regularPaint = Paint()..color = matchColor;
    final activePaint = Paint()..color = activeColor;
    for (final match in matches) {
      final isActive =
          activeMatch != null &&
          activeMatch!.pageNumber == match.pageNumber &&
          activeMatch!.startIndex == match.startIndex;
      final paint = isActive ? activePaint : regularPaint;
      for (final norm in match.normalizedRects) {
        final rect = Rect.fromLTRB(
          norm.left * size.width,
          norm.top * size.height,
          norm.right * size.width,
          norm.bottom * size.height,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1.5), const Radius.circular(2)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SearchHighlightPainter oldDelegate) {
    return oldDelegate.matches != matches ||
        oldDelegate.activeMatch != activeMatch ||
        oldDelegate.matchColor != matchColor ||
        oldDelegate.activeColor != activeColor;
  }
}
