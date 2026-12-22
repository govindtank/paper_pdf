import 'dart:ui' as ui;

import 'pdf_page_models.dart';

/// Abstract PDF document interface decoupling `paper_pdf`'s layout, caching,
/// transitions, and widgets from any specific rendering backend.
///
/// The default implementation uses `pdfrx` (PDFium). Custom implementations can
/// be injected via `PaperPdfSource.custom` for alternative engines, encrypted
/// containers, or deterministic widget tests.
abstract class PdfDocumentAdapter {
  /// Stable identifier used for caching and equality.
  String get documentId;

  /// Total number of pages in the document.
  int get pageCount;

  /// Page dimension and rotation metadata (index `0` corresponds to page `1`).
  List<PaperPdfPageInfo> get pages;

  /// Whether the underlying document has been disposed.
  bool get isDisposed;

  /// Renders page [pageNumber] (1-based) to a Flutter [ui.Image] with the
  /// requested pixel dimensions.
  ///
  /// Implementations should honor [cancellationToken] when possible and return
  /// `null` if canceled before completion.
  Future<ui.Image?> renderPage({
    required int pageNumber,
    required int width,
    required int height,
    ui.Color? backgroundColor,
    PaperRenderToken? cancellationToken,
  });

  /// Loads the document's Table of Contents outline tree.
  Future<List<PaperPdfOutlineItem>> loadOutline();

  /// Loads interactive links on [pageNumber] (1-based).
  Future<List<PaperPdfLink>> loadLinks(
    int pageNumber, {
    bool autoDetectLinks = true,
  });

  /// Extracts plain text for [pageNumber] (1-based).
  Future<String> loadPageText(int pageNumber);

  /// Searches [query] on [pageNumber] (1-based) and returns normalized match
  /// boxes.
  Future<List<PaperPdfSearchMatch>> searchPage(
    int pageNumber,
    String query, {
    bool caseSensitive = false,
  });

  /// Releases all native/memory resources held by this document.
  Future<void> dispose();
}
