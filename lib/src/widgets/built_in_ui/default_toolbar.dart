import 'package:flutter/material.dart';

import '../../controller/paper_pdf_controller.dart';
import '../../core/pdf_config.dart';
import '../../core/pdf_theme.dart';
import '../../core/pdf_types.dart';

/// Built-in Material 3 auto-hiding top HUD toolbar.
class PaperPdfTopToolbar extends StatelessWidget {
  /// Creates a [PaperPdfTopToolbar].
  const PaperPdfTopToolbar({
    super.key,
    required this.controller,
    required this.config,
    required this.theme,
    required this.onOpenOutline,
    required this.onOpenSettings,
  });

  /// Viewer controller.
  final PaperPdfController controller;

  /// Toolbar visibility configuration.
  final PaperPdfToolbarConfig config;

  /// Active visual theme.
  final PaperPdfTheme theme;

  /// Callback to open the outline / bookmarks sheet.
  final VoidCallback onOpenOutline;

  /// Callback to open the live reading settings sheet.
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = theme.toolbarColor ?? scheme.surface.withValues(alpha: 0.92);
    final fg = theme.toolbarForegroundColor ?? scheme.onSurface;
    final accent = theme.accentColor ?? scheme.primary;

    return ListenableBuilder(
      listenable: Listenable.merge([controller, controller.bookmarkStore]),
      builder: (context, _) {
        final isBookmarked = controller.bookmarkStore.isBookmarked(
          controller.currentPage,
        );
        return Material(
          color: bg,
          elevation: 3,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 54,
              child: Row(
                children: [
                  if (config.showOutline)
                    IconButton(
                      tooltip: 'Contents & bookmarks',
                      color: fg,
                      icon: const Icon(Icons.menu_book_rounded),
                      onPressed: onOpenOutline,
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        config.title ?? 'PDF Viewer',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  if (config.showSearch)
                    IconButton(
                      tooltip: 'Search text',
                      color: controller.isSearchVisible ? accent : fg,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => controller.setSearchVisible(
                        !controller.isSearchVisible,
                      ),
                    ),
                  if (config.showBookmarks)
                    IconButton(
                      tooltip: isBookmarked
                          ? 'Remove bookmark'
                          : 'Bookmark page',
                      color: isBookmarked ? accent : fg,
                      icon: Icon(
                        isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                      ),
                      onPressed: controller.pageCount > 0
                          ? controller.toggleCurrentPageBookmark
                          : null,
                    ),
                  if (config.showThumbnails)
                    IconButton(
                      tooltip: 'Thumbnails',
                      color: controller.isThumbnailsVisible ? accent : fg,
                      icon: const Icon(Icons.view_carousel_rounded),
                      onPressed: () => controller.setThumbnailsVisible(
                        !controller.isThumbnailsVisible,
                      ),
                    ),
                  if (config.showSettings)
                    IconButton(
                      tooltip: 'Reading settings',
                      color: fg,
                      icon: const Icon(Icons.tune_rounded),
                      onPressed: onOpenSettings,
                    ),
                  if (config.showFullscreen)
                    IconButton(
                      tooltip: controller.isFullscreen
                          ? 'Exit fullscreen'
                          : 'Fullscreen',
                      color: fg,
                      icon: Icon(
                        controller.isFullscreen
                            ? Icons.fullscreen_exit_rounded
                            : Icons.fullscreen_rounded,
                      ),
                      onPressed: controller.toggleFullscreen,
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

/// Built-in Material 3 bottom page navigation, slider, and zoom bar.
class PaperPdfBottomToolbar extends StatefulWidget {
  /// Creates a [PaperPdfBottomToolbar].
  const PaperPdfBottomToolbar({
    super.key,
    required this.controller,
    required this.config,
    required this.theme,
  });

  /// Viewer controller.
  final PaperPdfController controller;

  /// Toolbar visibility configuration.
  final PaperPdfToolbarConfig config;

  /// Active visual theme.
  final PaperPdfTheme theme;

  @override
  State<PaperPdfBottomToolbar> createState() => _PaperPdfBottomToolbarState();
}

class _PaperPdfBottomToolbarState extends State<PaperPdfBottomToolbar> {
  double? _scrubValue;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg =
        widget.theme.toolbarColor ?? scheme.surface.withValues(alpha: 0.92);
    final fg = widget.theme.toolbarForegroundColor ?? scheme.onSurface;
    final accent = widget.theme.accentColor ?? scheme.primary;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final total = ctrl.pageCount;
        final displayPage = _scrubValue?.round() ?? ctrl.currentPage;
        final isRtl = ctrl.readingDirection == PaperPdfReadingDirection.rtl;

        final pageLabel = total <= 0
            ? '—'
            : (ctrl.visiblePages.length == 2
                  ? '${ctrl.visiblePages.first}–${ctrl.visiblePages.last} / $total'
                  : '$displayPage / $total');

        return Material(
          color: bg,
          elevation: 4,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    tooltip: isRtl ? 'Next page' : 'Previous page',
                    visualDensity: VisualDensity.compact,
                    color: fg,
                    onPressed: isRtl
                        ? (ctrl.canGoNext ? ctrl.nextPage : null)
                        : (ctrl.canGoPrevious ? ctrl.previousPage : null),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  if (widget.config.showPageSlider && total > 1)
                    Expanded(
                      child: Directionality(
                        textDirection: isRtl
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: accent,
                            thumbColor: accent,
                            inactiveTrackColor: fg.withValues(alpha: 0.2),
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 7,
                            ),
                          ),
                          child: Slider(
                            value: displayPage.toDouble().clamp(
                              1,
                              total.toDouble(),
                            ),
                            min: 1,
                            max: total.toDouble(),
                            divisions: total > 1 ? total - 1 : null,
                            label: '$displayPage',
                            onChanged: (v) => setState(() => _scrubValue = v),
                            onChangeEnd: (v) {
                              setState(() => _scrubValue = null);
                              ctrl.animateToPage(v.round());
                            },
                          ),
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      pageLabel,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: fg,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: isRtl ? 'Previous page' : 'Next page',
                    visualDensity: VisualDensity.compact,
                    color: fg,
                    onPressed: isRtl
                        ? (ctrl.canGoPrevious ? ctrl.previousPage : null)
                        : (ctrl.canGoNext ? ctrl.nextPage : null),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                  if (widget.config.showZoomControls) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Zoom out',
                      visualDensity: VisualDensity.compact,
                      color: fg,
                      onPressed: ctrl.zoomScale > 1.05
                          ? () => ctrl.setZoom(ctrl.zoomScale - 0.5)
                          : null,
                      icon: const Icon(Icons.remove_rounded, size: 20),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: ctrl.resetZoom,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Text(
                          '${(ctrl.zoomScale * 100).round()}%',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: fg,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Zoom in',
                      visualDensity: VisualDensity.compact,
                      color: fg,
                      onPressed: ctrl.zoomScale < 3.95
                          ? () => ctrl.setZoom(ctrl.zoomScale + 0.5)
                          : null,
                      icon: const Icon(Icons.add_rounded, size: 20),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
