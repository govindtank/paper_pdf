import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

import '../core/pdf_exceptions.dart';
import '../core/pdf_source.dart';
import 'pdf_document_adapter.dart';
import 'pdf_page_models.dart';

/// Opens a [PaperPdfSource] using the production `pdfrx` (PDFium) backend.
Future<PdfDocumentAdapter> openWithPdfrx(
  PaperPdfSource source, {
  String? password,
  void Function(PaperPdfLoadProgress progress)? onProgress,
}) async {
  if (source is CustomPaperPdfSource) {
    return source.loader();
  }

  await pdfrxFlutterInitialize(dismissPdfiumWasmWarnings: true);

  var providedPasswordOnce = false;
  FutureOr<String?> passwordProvider() {
    if (providedPasswordOnce) return null;
    final candidate = password ?? _extractSourcePassword(source);
    if (candidate == null) return null;
    providedPasswordOnce = true;
    return candidate;
  }

  try {
    final PdfDocument doc;
    switch (source) {
      case AssetPaperPdfSource():
        doc = await PdfDocument.openAsset(
          source.assetPath,
          passwordProvider: passwordProvider,
          firstAttemptByEmptyPassword:
              password == null && source.password == null,
          useProgressiveLoading: source.progressiveLoading,
        );
      case FilePaperPdfSource():
        if (kIsWeb) {
          throw const PaperPdfUnsupportedException(
            'PaperPdfSource.file is not supported on Flutter Web. '
            'Use PaperPdfSource.bytes or PaperPdfSource.network instead.',
          );
        }
        doc = await PdfDocument.openFile(
          source.path,
          passwordProvider: passwordProvider,
          firstAttemptByEmptyPassword:
              password == null && source.password == null,
          useProgressiveLoading: source.progressiveLoading,
        );
      case BytesPaperPdfSource():
        doc = await PdfDocument.openData(
          source.bytes,
          sourceName:
              source.cacheKey ?? 'bytes_${identityHashCode(source.bytes)}',
          passwordProvider: passwordProvider,
          firstAttemptByEmptyPassword:
              password == null && source.password == null,
          useProgressiveLoading: source.progressiveLoading,
        );
      case NetworkPaperPdfSource():
        final uri = source.resolveUri();
        doc = await PdfDocument.openUri(
          uri,
          passwordProvider: passwordProvider,
          firstAttemptByEmptyPassword:
              password == null && source.password == null,
          useProgressiveLoading: source.progressiveLoading,
          headers: source.headers,
          timeout: source.timeout,
          withCredentials: source.withCredentials,
          preferRangeAccess: source.preferRangeAccess,
          progressCallback: onProgress == null
              ? null
              : (received, [total]) {
                  onProgress(
                    PaperPdfLoadProgress(
                      receivedBytes: received,
                      totalBytes: total,
                    ),
                  );
                },
        );
      case CustomPaperPdfSource():
        return source.loader();
    }

    return PdfrxDocumentAdapter(
      document: doc,
      documentId: _documentIdForSource(source, doc),
    );
  } on PaperPdfException {
    rethrow;
  } on PdfPasswordException catch (error, stackTrace) {
    throw PaperPdfPasswordException(
      error.message,
      isWrongPassword:
          providedPasswordOnce || (password != null && password.isNotEmpty),
      cause: error,
      stackTrace: stackTrace,
    );
  } on PdfException catch (error, stackTrace) {
    final msg = error.message.toLowerCase();
    if (msg.contains('password')) {
      throw PaperPdfPasswordException(
        error.message,
        isWrongPassword: providedPasswordOnce,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (source is NetworkPaperPdfSource &&
        (msg.contains('http') ||
            msg.contains('socket') ||
            msg.contains('network') ||
            msg.contains('failed to fetch') ||
            msg.contains('cors') ||
            msg.contains('xmlhttprequest'))) {
      throw PaperPdfNetworkException(
        error.message,
        likelyCorsError: kIsWeb,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    throw PaperPdfCorruptedException(
      error.message,
      cause: error,
      stackTrace: stackTrace,
    );
  } catch (error, stackTrace) {
    final msg = error.toString().toLowerCase();
    if (source is NetworkPaperPdfSource) {
      final isCors =
          kIsWeb &&
          (msg.contains('cors') ||
              msg.contains('failed to fetch') ||
              msg.contains('xmlhttprequest') ||
              msg.contains('clientexception'));
      throw PaperPdfNetworkException(
        isCors
            ? 'Failed to fetch PDF on Web (likely blocked by CORS). '
                  'Configure corsProxyUrl or urlTransformer on PaperPdfSource.network.'
            : error.toString(),
        likelyCorsError: isCors,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    throw PaperPdfUnknownException(
      error.toString(),
      cause: error,
      stackTrace: stackTrace,
    );
  }
}

String? _extractSourcePassword(PaperPdfSource source) {
  return switch (source) {
    AssetPaperPdfSource(:final password) => password,
    FilePaperPdfSource(:final password) => password,
    BytesPaperPdfSource(:final password) => password,
    NetworkPaperPdfSource(:final password) => password,
    CustomPaperPdfSource() => null,
  };
}

String _documentIdForSource(PaperPdfSource source, PdfDocument doc) {
  return switch (source) {
    AssetPaperPdfSource(:final assetPath) => 'asset:$assetPath',
    FilePaperPdfSource(:final path) => 'file:$path',
    BytesPaperPdfSource(:final cacheKey, :final bytes) =>
      'bytes:${cacheKey ?? identityHashCode(bytes)}',
    NetworkPaperPdfSource() => 'net:${source.resolveUri()}',
    CustomPaperPdfSource(:final cacheKey) =>
      'custom:${cacheKey ?? doc.sourceName}',
  };
}

/// Production [PdfDocumentAdapter] backed by `pdfrx` (PDFium).
class PdfrxDocumentAdapter implements PdfDocumentAdapter {
  /// Creates a [PdfrxDocumentAdapter] wrapping an opened [PdfDocument].
  PdfrxDocumentAdapter({
    required PdfDocument document,
    required this.documentId,
  }) : _document = document,
       _pages = List<PaperPdfPageInfo>.unmodifiable(
         document.pages.map(
           (page) => PaperPdfPageInfo(
             pageNumber: page.pageNumber,
             width: page.width,
             height: page.height,
             rotationDegrees: page.rotation.index * 90,
           ),
         ),
       );

  final PdfDocument _document;
  final List<PaperPdfPageInfo> _pages;
  final Map<int, PdfPageText> _textCache = {};
  bool _disposed = false;

  @override
  final String documentId;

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
    if (pageNumber < 1 || pageNumber > _document.pages.length) return null;

    final page = _document.pages[pageNumber - 1];
    final safeW = width.clamp(1, 8192);
    final safeH = height.clamp(1, 8192);
    final pdfrxToken = page.createCancellationToken();
    cancellationToken?.onCancel(pdfrxToken.cancel);

    PdfImage? rendered;
    try {
      rendered = await page.render(
        width: safeW,
        height: safeH,
        fullWidth: safeW.toDouble(),
        fullHeight: safeH.toDouble(),
        backgroundColor: backgroundColor?.toARGB32() ?? 0xFFFFFFFF,
        cancellationToken: pdfrxToken,
      );
      if (rendered == null ||
          _disposed ||
          (cancellationToken?.isCanceled ?? false)) {
        return null;
      }
      final image = await rendered.createImage();
      if (_disposed || (cancellationToken?.isCanceled ?? false)) {
        image.dispose();
        return null;
      }
      return image;
    } catch (_) {
      if (_disposed || (cancellationToken?.isCanceled ?? false)) {
        return null;
      }
      rethrow;
    } finally {
      rendered?.dispose();
    }
  }

  @override
  Future<List<PaperPdfOutlineItem>> loadOutline() async {
    if (_disposed) return const [];
    final nodes = await _document.loadOutline();
    return nodes.map(_mapOutlineNode).toList(growable: false);
  }

  PaperPdfOutlineItem _mapOutlineNode(PdfOutlineNode node) {
    return PaperPdfOutlineItem(
      title: node.title,
      pageNumber: node.dest?.pageNumber,
      children: node.children.map(_mapOutlineNode).toList(growable: false),
    );
  }

  @override
  Future<List<PaperPdfLink>> loadLinks(
    int pageNumber, {
    bool autoDetectLinks = true,
  }) async {
    if (_disposed || pageNumber < 1 || pageNumber > _document.pages.length) {
      return const [];
    }
    final page = _document.pages[pageNumber - 1];
    final links = await page.loadLinks(
      compact: true,
      enableAutoLinkDetection: autoDetectLinks,
    );
    if (_disposed) return const [];

    return links
        .map((link) {
          final normalized = link.rects
              .map((rect) => _normalizePdfRect(rect, page))
              .where((r) => !r.isEmpty)
              .toList(growable: false);
          return PaperPdfLink(
            pageNumber: pageNumber,
            normalizedRects: normalized,
            url: link.url,
            destinationPageNumber: link.dest?.pageNumber,
          );
        })
        .where((link) => link.normalizedRects.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<String> loadPageText(int pageNumber) async {
    final text = await _loadStructuredText(pageNumber);
    return text?.fullText ?? '';
  }

  @override
  Future<List<PaperPdfSearchMatch>> searchPage(
    int pageNumber,
    String query, {
    bool caseSensitive = false,
  }) async {
    final trimmed = query;
    if (_disposed || trimmed.isEmpty) return const [];
    final pageText = await _loadStructuredText(pageNumber);
    if (_disposed || pageText == null || pageText.fullText.isEmpty) {
      return const [];
    }

    final page = _document.pages[pageNumber - 1];
    final results = <PaperPdfSearchMatch>[];
    await for (final match in pageText.allMatches(
      trimmed,
      caseInsensitive: !caseSensitive,
    )) {
      if (_disposed) break;
      final normalizedRect = _normalizePdfRect(match.bounds, page);
      final snippet = _buildSnippet(pageText.fullText, match.start, match.end);
      results.add(
        PaperPdfSearchMatch(
          pageNumber: pageNumber,
          startIndex: match.start,
          endIndex: match.end,
          snippet: snippet,
          normalizedRects: normalizedRect.isEmpty ? const [] : [normalizedRect],
        ),
      );
    }
    return results;
  }

  Future<PdfPageText?> _loadStructuredText(int pageNumber) async {
    if (_disposed || pageNumber < 1 || pageNumber > _document.pages.length) {
      return null;
    }
    final cached = _textCache[pageNumber];
    if (cached != null) return cached;
    final page = _document.pages[pageNumber - 1];
    final loaded = await page.loadStructuredText();
    if (!_disposed) {
      _textCache[pageNumber] = loaded;
    }
    return loaded;
  }

  ui.Rect _normalizePdfRect(PdfRect pdfRect, PdfPage page) {
    final w = page.width <= 0 ? 1.0 : page.width;
    final h = page.height <= 0 ? 1.0 : page.height;
    final rect = pdfRect.toRect(page: page, scaledPageSize: ui.Size(w, h));
    final left = (rect.left / w).clamp(0.0, 1.0);
    final top = (rect.top / h).clamp(0.0, 1.0);
    final right = (rect.right / w).clamp(0.0, 1.0);
    final bottom = (rect.bottom / h).clamp(0.0, 1.0);
    if (right <= left || bottom <= top) return ui.Rect.zero;
    return ui.Rect.fromLTRB(left, top, right, bottom);
  }

  String _buildSnippet(String fullText, int start, int end) {
    const contextChars = 28;
    final s = (start - contextChars).clamp(0, fullText.length);
    final e = (end + contextChars).clamp(0, fullText.length);
    final raw = fullText.substring(s, e).replaceAll(RegExp(r'\s+'), ' ').trim();
    final prefix = s > 0 ? '…' : '';
    final suffix = e < fullText.length ? '…' : '';
    return '$prefix$raw$suffix';
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _textCache.clear();
    await _document.dispose();
  }
}
