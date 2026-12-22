import 'package:flutter/material.dart';

import '../../controller/search_controller.dart';

/// Floating Material 3 full-text search bar with hit count and prev/next
/// navigation.
class PaperPdfSearchBarOverlay extends StatefulWidget {
  /// Creates a [PaperPdfSearchBarOverlay].
  const PaperPdfSearchBarOverlay({
    super.key,
    required this.searchController,
    required this.onClose,
    this.backgroundColor,
    this.foregroundColor,
  });

  /// Reactive search controller.
  final PaperPdfSearchController searchController;

  /// Callback invoked when the user dismisses the search bar.
  final VoidCallback onClose;

  /// Optional custom surface color.
  final Color? backgroundColor;

  /// Optional custom icon/text color.
  final Color? foregroundColor;

  @override
  State<PaperPdfSearchBarOverlay> createState() =>
      _PaperPdfSearchBarOverlayState();
}

class _PaperPdfSearchBarOverlayState extends State<PaperPdfSearchBarOverlay> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: widget.searchController.query,
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = widget.backgroundColor ?? scheme.surface.withValues(alpha: 0.96);
    final fg = widget.foregroundColor ?? scheme.onSurface;

    return ListenableBuilder(
      listenable: widget.searchController,
      builder: (context, _) {
        final ctrl = widget.searchController;
        final hasQuery = ctrl.query.trim().isNotEmpty;
        final countLabel = !hasQuery
            ? ''
            : ctrl.matches.isEmpty
            ? (ctrl.isSearching ? '…' : '0/0')
            : '${ctrl.currentIndex + 1}/${ctrl.matches.length}';

        return Material(
          color: bg,
          elevation: 6,
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: fg.withValues(alpha: 0.75)),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    autofocus: true,
                    style: TextStyle(color: fg),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: 'Find in document…',
                      hintStyle: TextStyle(color: fg.withValues(alpha: 0.5)),
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: ctrl.search,
                    onSubmitted: (_) {
                      if (ctrl.matches.isNotEmpty) {
                        ctrl.nextMatch();
                      } else {
                        ctrl.search(_textController.text, immediate: true);
                      }
                    },
                  ),
                ),
                if (ctrl.isSearching)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (countLabel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      countLabel,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: fg.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Previous match',
                  visualDensity: VisualDensity.compact,
                  color: fg,
                  onPressed: ctrl.matches.isEmpty ? null : ctrl.previousMatch,
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
                IconButton(
                  tooltip: 'Next match',
                  visualDensity: VisualDensity.compact,
                  color: fg,
                  onPressed: ctrl.matches.isEmpty ? null : ctrl.nextMatch,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
                IconButton(
                  tooltip: 'Close search',
                  visualDensity: VisualDensity.compact,
                  color: fg,
                  onPressed: () {
                    ctrl.clear();
                    widget.onClose();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
