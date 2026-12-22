import 'dart:typed_data';

import '../engine/pdf_document_adapter.dart';

/// Function that transforms a network URL before fetching (for example, to
/// route through a CORS proxy on Flutter Web).
typedef PaperPdfUrlTransformer = Uri Function(Uri originalUri);

/// Describes where a PDF document should be loaded from.
///
/// Use one of the named constructors:
/// - [PaperPdfSource.asset] for bundled Flutter assets.
/// - [PaperPdfSource.file] for local file system paths (non-Web platforms).
/// - [PaperPdfSource.bytes] for in-memory PDF bytes.
/// - [PaperPdfSource.network] for HTTP/HTTPS URLs.
/// - [PaperPdfSource.custom] for custom [PdfDocumentAdapter] implementations.
sealed class PaperPdfSource {
  const PaperPdfSource();

  /// Loads a PDF bundled as a Flutter asset.
  const factory PaperPdfSource.asset(
    String assetPath, {
    String? password,
    bool progressiveLoading,
  }) = AssetPaperPdfSource;

  /// Loads a PDF from a local filesystem path.
  ///
  /// Not supported on Flutter Web; use [PaperPdfSource.bytes] or
  /// [PaperPdfSource.network] on the web.
  const factory PaperPdfSource.file(
    String path, {
    String? password,
    bool progressiveLoading,
  }) = FilePaperPdfSource;

  /// Loads a PDF directly from in-memory bytes.
  const factory PaperPdfSource.bytes(
    Uint8List bytes, {
    String? cacheKey,
    String? password,
    bool progressiveLoading,
  }) = BytesPaperPdfSource;

  /// Loads a PDF from a remote HTTP/HTTPS URL.
  ///
  /// On Flutter Web, remote servers without permissive CORS headers may fail to
  /// load directly. Provide [corsProxyUrl] or [urlTransformer] to route
  /// requests through your proxy endpoint when needed.
  const factory PaperPdfSource.network(
    String url, {
    Map<String, String>? headers,
    Duration? timeout,
    String? password,
    bool withCredentials,
    bool preferRangeAccess,
    bool progressiveLoading,
    String? corsProxyUrl,
    PaperPdfUrlTransformer? urlTransformer,
  }) = NetworkPaperPdfSource;

  /// Loads a PDF using a caller-supplied [PdfDocumentAdapter] factory.
  ///
  /// Useful for custom storage backends, encryption schemes, or deterministic
  /// testing without native PDFium binaries.
  const factory PaperPdfSource.custom(
    Future<PdfDocumentAdapter> Function() loader, {
    String? cacheKey,
  }) = CustomPaperPdfSource;
}

/// Asset-backed [PaperPdfSource].
final class AssetPaperPdfSource extends PaperPdfSource {
  /// Creates an asset-backed PDF source.
  const AssetPaperPdfSource(
    this.assetPath, {
    this.password,
    this.progressiveLoading = false,
  });

  /// Asset key path (for example, `'assets/sample.pdf'`).
  final String assetPath;

  /// Optional initial password for encrypted documents.
  final String? password;

  /// Whether to allow progressive page metadata loading for large files.
  final bool progressiveLoading;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssetPaperPdfSource &&
          other.assetPath == assetPath &&
          other.password == password &&
          other.progressiveLoading == progressiveLoading;

  @override
  int get hashCode => Object.hash(assetPath, password, progressiveLoading);
}

/// Local-file-backed [PaperPdfSource].
final class FilePaperPdfSource extends PaperPdfSource {
  /// Creates a local-file-backed PDF source.
  const FilePaperPdfSource(
    this.path, {
    this.password,
    this.progressiveLoading = false,
  });

  /// Absolute or relative filesystem path to the PDF file.
  final String path;

  /// Optional initial password for encrypted documents.
  final String? password;

  /// Whether to allow progressive page metadata loading for large files.
  final bool progressiveLoading;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FilePaperPdfSource &&
          other.path == path &&
          other.password == password &&
          other.progressiveLoading == progressiveLoading;

  @override
  int get hashCode => Object.hash(path, password, progressiveLoading);
}

/// In-memory-bytes-backed [PaperPdfSource].
final class BytesPaperPdfSource extends PaperPdfSource {
  /// Creates a bytes-backed PDF source.
  const BytesPaperPdfSource(
    this.bytes, {
    this.cacheKey,
    this.password,
    this.progressiveLoading = false,
  });

  /// Raw PDF binary content.
  final Uint8List bytes;

  /// Optional stable identifier used to distinguish documents in caches.
  final String? cacheKey;

  /// Optional initial password for encrypted documents.
  final String? password;

  /// Whether to allow progressive page metadata loading for large files.
  final bool progressiveLoading;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BytesPaperPdfSource &&
          identical(other.bytes, bytes) &&
          other.cacheKey == cacheKey &&
          other.password == password &&
          other.progressiveLoading == progressiveLoading;

  @override
  int get hashCode => Object.hash(
    identityHashCode(bytes),
    cacheKey,
    password,
    progressiveLoading,
  );
}

/// Network-URL-backed [PaperPdfSource].
final class NetworkPaperPdfSource extends PaperPdfSource {
  /// Creates a network-URL-backed PDF source.
  const NetworkPaperPdfSource(
    this.url, {
    this.headers,
    this.timeout,
    this.password,
    this.withCredentials = false,
    this.preferRangeAccess = false,
    this.progressiveLoading = false,
    this.corsProxyUrl,
    this.urlTransformer,
  });

  /// HTTP/HTTPS URL pointing to the PDF document.
  final String url;

  /// Optional HTTP request headers (for example, authorization tokens).
  final Map<String, String>? headers;

  /// Optional request timeout (effective on non-Web platforms).
  final Duration? timeout;

  /// Optional initial password for encrypted documents.
  final String? password;

  /// Whether to send cookies/credentials on cross-origin Web requests.
  final bool withCredentials;

  /// Whether to prefer HTTP range requests when supported by the server.
  final bool preferRangeAccess;

  /// Whether to allow progressive page metadata loading for large files.
  final bool progressiveLoading;

  /// Optional CORS proxy prefix URL (used mainly on Flutter Web).
  ///
  /// The target URL is URL-encoded and appended when [corsProxyUrl] does not
  /// contain `{url}`; otherwise `{url}` is replaced with the encoded target URL.
  final String? corsProxyUrl;

  /// Optional custom URL transformer invoked before downloading.
  final PaperPdfUrlTransformer? urlTransformer;

  /// Resolves the effective [Uri] taking [urlTransformer] and [corsProxyUrl]
  /// into account.
  Uri resolveUri({bool applyCorsProxy = true}) {
    final parsed = Uri.parse(url);
    final transformed = urlTransformer != null
        ? urlTransformer!(parsed)
        : parsed;
    if (!applyCorsProxy || corsProxyUrl == null || corsProxyUrl!.isEmpty) {
      return transformed;
    }
    final encoded = Uri.encodeComponent(transformed.toString());
    final proxy = corsProxyUrl!;
    if (proxy.contains('{url}')) {
      return Uri.parse(proxy.replaceAll('{url}', encoded));
    }
    return Uri.parse('$proxy$encoded');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NetworkPaperPdfSource &&
          other.url == url &&
          other.timeout == timeout &&
          other.password == password &&
          other.withCredentials == withCredentials &&
          other.preferRangeAccess == preferRangeAccess &&
          other.progressiveLoading == progressiveLoading &&
          other.corsProxyUrl == corsProxyUrl &&
          _mapsEqual(other.headers, headers);

  @override
  int get hashCode => Object.hash(
    url,
    timeout,
    password,
    withCredentials,
    preferRangeAccess,
    progressiveLoading,
    corsProxyUrl,
    headers == null ? null : Object.hashAll(headers!.entries),
  );
}

/// Custom-adapter-backed [PaperPdfSource].
final class CustomPaperPdfSource extends PaperPdfSource {
  /// Creates a custom-adapter-backed PDF source.
  const CustomPaperPdfSource(this.loader, {this.cacheKey});

  /// Factory returning an opened [PdfDocumentAdapter].
  final Future<PdfDocumentAdapter> Function() loader;

  /// Optional stable cache key for equality comparisons.
  final String? cacheKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomPaperPdfSource &&
          other.cacheKey == cacheKey &&
          (cacheKey != null || identical(other.loader, loader));

  @override
  int get hashCode =>
      cacheKey != null ? cacheKey.hashCode : identityHashCode(loader);
}

bool _mapsEqual(Map<String, String>? a, Map<String, String>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}
