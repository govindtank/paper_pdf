import 'dart:async';
import 'dart:ui' as ui;

import 'package:paper_pdf/paper_pdf.dart';

/// Deterministic in-memory [PdfDocumentAdapter] for unit and widget tests.
class FakePdfDocumentAdapter implements PdfDocumentAdapter {
  FakePdfDocumentAdapter({
    this.documentId = 'fake-doc',
    int pageCount = 6,
    List<PaperPdfPageInfo>? customPages,
    this.outline = const [],
    this.pageTexts = const {},
    this.pageLinks = const {},
    this.renderDelay = Duration.zero,
  }) : _pages =
           customPages ??
           List<PaperPdfPageInfo>.generate(
             pageCount,
             (i) =>
                 PaperPdfPageInfo(pageNumber: i + 1, width: 600, height: 800),
           );

  @override
  final String documentId;

  final List<PaperPdfPageInfo> _pages;
  final List<PaperPdfOutlineItem> outline;
  final Map<int, String> pageTexts;
  final Map<int, List<PaperPdfLink>> pageLinks;
  final Duration renderDelay;

  final List<int> renderedPages = <int>[];
  int maxSimultaneousRenders = 0;
  int _activeRenders = 0;
  bool _disposed = false;

  @override
  int get pageCount => _pages.length;

  @override
  List<PaperPdfPageInfo> get pages => _pages;

  @override
  bool get isDisposed => _disposed;

  @override
  Future<ui.Image?> renderPage({
    required int pageNumber,
    required int width,
    required int height,
    ui.Color? backgroundColor,
    PaperRenderToken? cancellationToken,
  }) async {
    if (_disposed || (cancellationToken?.isCanceled ?? false)) return null;
    _activeRenders++;
    if (_activeRenders > maxSimultaneousRenders) {
      maxSimultaneousRenders = _activeRenders;
    }
    renderedPages.add(pageNumber);

    try {
      if (renderDelay > Duration.zero) {
        await Future<void>.delayed(renderDelay);
      }
      if (_disposed || (cancellationToken?.isCanceled ?? false)) return null;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      final w = width.clamp(1, 2048).toDouble();
      final h = height.clamp(1, 2048).toDouble();
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = backgroundColor ?? const ui.Color(0xFFFFFFFF),
      );
      final hue = ((pageNumber * 47) % 255).toInt();
      canvas.drawRect(
        ui.Rect.fromLTWH(w * 0.1, h * 0.1, w * 0.8, h * 0.15),
        ui.Paint()..color = ui.Color.fromARGB(255, hue, 120, 210),
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        width.clamp(1, 2048),
        height.clamp(1, 2048),
      );
      picture.dispose();
      return image;
    } finally {
      _activeRenders--;
    }
  }

  @override
  Future<List<PaperPdfOutlineItem>> loadOutline() async => outline;

  @override
  Future<List<PaperPdfLink>> loadLinks(
    int pageNumber, {
    bool autoDetectLinks = true,
  }) async => pageLinks[pageNumber] ?? const [];

  @override
  Future<String> loadPageText(int pageNumber) async =>
      pageTexts[pageNumber] ?? 'Sample content on page $pageNumber';

  @override
  Future<List<PaperPdfSearchMatch>> searchPage(
    int pageNumber,
    String query, {
    bool caseSensitive = false,
  }) async {
    final text = await loadPageText(pageNumber);
    final hay = caseSensitive ? text : text.toLowerCase();
    final needle = caseSensitive ? query : query.toLowerCase();
    final matches = <PaperPdfSearchMatch>[];
    var start = 0;
    while (true) {
      final idx = hay.indexOf(needle, start);
      if (idx == -1) break;
      matches.add(
        PaperPdfSearchMatch(
          pageNumber: pageNumber,
          startIndex: idx,
          endIndex: idx + needle.length,
          snippet: text,
          normalizedRects: const [ui.Rect.fromLTRB(0.1, 0.2, 0.5, 0.26)],
        ),
      );
      start = idx + needle.length;
    }
    return matches;
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
  }
}

/// Helper creating a small solid-color [ui.Image] directly for unit tests.
Future<ui.Image> makeTestImage({int width = 10, int height = 10}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}
