import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/pdf_types.dart';

/// Intent to advance to the next page/spread.
class PaperNextPageIntent extends Intent {
  /// Creates a [PaperNextPageIntent].
  const PaperNextPageIntent();
}

/// Intent to go back to the previous page/spread.
class PaperPreviousPageIntent extends Intent {
  /// Creates a [PaperPreviousPageIntent].
  const PaperPreviousPageIntent();
}

/// Intent to jump to the first page.
class PaperFirstPageIntent extends Intent {
  /// Creates a [PaperFirstPageIntent].
  const PaperFirstPageIntent();
}

/// Intent to jump to the last page.
class PaperLastPageIntent extends Intent {
  /// Creates a [PaperLastPageIntent].
  const PaperLastPageIntent();
}

/// Intent to zoom in.
class PaperZoomInIntent extends Intent {
  /// Creates a [PaperZoomInIntent].
  const PaperZoomInIntent();
}

/// Intent to zoom out.
class PaperZoomOutIntent extends Intent {
  /// Creates a [PaperZoomOutIntent].
  const PaperZoomOutIntent();
}

/// Intent to reset zoom to `1.0x`.
class PaperZoomResetIntent extends Intent {
  /// Creates a [PaperZoomResetIntent].
  const PaperZoomResetIntent();
}

/// Intent to open full-text search.
class PaperOpenSearchIntent extends Intent {
  /// Creates a [PaperOpenSearchIntent].
  const PaperOpenSearchIntent();
}

/// Intent to dismiss overlays or exit fullscreen.
class PaperDismissIntent extends Intent {
  /// Creates a [PaperDismissIntent].
  const PaperDismissIntent();
}

/// Builds RTL-aware keyboard shortcuts for desktop and web ergonomics.
Map<ShortcutActivator, Intent> buildPaperPdfShortcuts(
  PaperPdfReadingDirection readingDirection,
) {
  final isRtl = readingDirection == PaperPdfReadingDirection.rtl;
  return <ShortcutActivator, Intent>{
    const SingleActivator(LogicalKeyboardKey.arrowRight): isRtl
        ? const PaperPreviousPageIntent()
        : const PaperNextPageIntent(),
    const SingleActivator(LogicalKeyboardKey.arrowLeft): isRtl
        ? const PaperNextPageIntent()
        : const PaperPreviousPageIntent(),
    const SingleActivator(LogicalKeyboardKey.pageDown):
        const PaperNextPageIntent(),
    const SingleActivator(LogicalKeyboardKey.pageUp):
        const PaperPreviousPageIntent(),
    const SingleActivator(LogicalKeyboardKey.space):
        const PaperNextPageIntent(),
    const SingleActivator(LogicalKeyboardKey.home):
        const PaperFirstPageIntent(),
    const SingleActivator(LogicalKeyboardKey.end): const PaperLastPageIntent(),
    const SingleActivator(LogicalKeyboardKey.equal, control: true):
        const PaperZoomInIntent(),
    const SingleActivator(LogicalKeyboardKey.equal, meta: true):
        const PaperZoomInIntent(),
    const SingleActivator(LogicalKeyboardKey.minus, control: true):
        const PaperZoomOutIntent(),
    const SingleActivator(LogicalKeyboardKey.minus, meta: true):
        const PaperZoomOutIntent(),
    const SingleActivator(LogicalKeyboardKey.digit0, control: true):
        const PaperZoomResetIntent(),
    const SingleActivator(LogicalKeyboardKey.digit0, meta: true):
        const PaperZoomResetIntent(),
    const SingleActivator(LogicalKeyboardKey.keyF, control: true):
        const PaperOpenSearchIntent(),
    const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
        const PaperOpenSearchIntent(),
    const SingleActivator(LogicalKeyboardKey.escape):
        const PaperDismissIntent(),
  };
}
