import 'package:flutter/material.dart';

import '../../core/pdf_theme.dart';
import '../../engine/pdf_page_cache.dart';
import '../../engine/pdf_page_models.dart';
import '../../engine/render_scheduler.dart';
import '../pdf_page_surface.dart';

/// Collapsible lazy-rendered filmstrip thumbnail bar for fast visual jumping.
class PaperPdfThumbnailStrip extends StatefulWidget {
  /// Creates a [PaperPdfThumbnailStrip].
  const PaperPdfThumbnailStrip({
    super.key,
    required this.pages,
    required this.scheduler,
    required this.theme,
    required this.colorFilter,
    required this.currentPage,
    required this.visiblePages,
    required this.onSelectPage,
  });

  /// Metadata for all pages.
  final List<PaperPdfPageInfo> pages;

  /// Priority render scheduler.
  final PdfRenderScheduler scheduler;

  /// Active visual theme.
  final PaperPdfTheme theme;

  /// Resolved reading color filter.
  final ColorFilter? colorFilter;

  /// Primary active page (1-based).
  final int currentPage;

  /// Currently visible 1-based page numbers.
  final List<int> visiblePages;

  /// Called when the user taps a thumbnail.
  final ValueChanged<int> onSelectPage;

  @override
  State<PaperPdfThumbnailStrip> createState() => _PaperPdfThumbnailStripState();
}

class _PaperPdfThumbnailStripState extends State<PaperPdfThumbnailStrip> {
  final ScrollController _scrollController = ScrollController();
  static const double _itemWidth = 64.0;
  static const double _itemSpacing = 10.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _centerActive());
  }

  @override
  void didUpdateWidget(covariant PaperPdfThumbnailStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentPage != widget.currentPage) {
      _centerActive();
    }
  }

  void _centerActive() {
    if (!_scrollController.hasClients) return;
    const stride = _itemWidth + _itemSpacing;
    final target =
        ((widget.currentPage - 1) * stride) -
        (_scrollController.position.viewportDimension - _itemWidth) / 2;
    _scrollController.animateTo(
      target.clamp(0.0, _scrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.theme.accentColor ?? scheme.primary;
    final bg =
        widget.theme.toolbarColor ?? scheme.surface.withValues(alpha: 0.94);

    return Material(
      color: bg,
      elevation: 6,
      child: SizedBox(
        height: 112,
        child: ListView.separated(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          itemCount: widget.pages.length,
          separatorBuilder: (_, _) => const SizedBox(width: _itemSpacing),
          itemBuilder: (context, index) {
            final info = widget.pages[index];
            final isVisible = widget.visiblePages.contains(info.pageNumber);
            const thumbH = 70.0;
            final thumbW = (thumbH * info.aspectRatio).clamp(40.0, 82.0);
            return InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => widget.onSelectPage(info.pageNumber),
              child: SizedBox(
                width: _itemWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: thumbW,
                      height: thumbH,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isVisible ? accent : Colors.black26,
                          width: isVisible ? 2.2 : 0.8,
                        ),
                      ),
                      child: PdfPageSurface(
                        pageNumber: info.pageNumber,
                        pageInfo: info,
                        scheduler: widget.scheduler,
                        theme: widget.theme,
                        colorFilter: widget.colorFilter,
                        targetPixelWidth: 180,
                        tier: PdfRenderTier.thumbnail,
                        priority: PdfRenderPriority.filmstrip,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${info.pageNumber}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: isVisible
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isVisible
                            ? accent
                            : (widget.theme.toolbarForegroundColor ??
                                  scheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
