/// Base exception class for errors emitted by `paper_pdf`.
sealed class PaperPdfException implements Exception {
  /// Creates a [PaperPdfException].
  const PaperPdfException(this.message, {this.cause, this.stackTrace});

  /// Human-readable description of the failure.
  final String message;

  /// Original underlying error object, if any.
  final Object? cause;

  /// Stack trace associated with [cause], if any.
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when a PDF is encrypted and requires a password or the provided
/// password was rejected.
final class PaperPdfPasswordException extends PaperPdfException {
  /// Creates a [PaperPdfPasswordException].
  const PaperPdfPasswordException(
    super.message, {
    this.isWrongPassword = false,
    super.cause,
    super.stackTrace,
  });

  /// Whether at least one non-empty password attempt was already rejected.
  final bool isWrongPassword;
}

/// Thrown when the PDF data cannot be parsed or is corrupted.
final class PaperPdfCorruptedException extends PaperPdfException {
  /// Creates a [PaperPdfCorruptedException].
  const PaperPdfCorruptedException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when a remote PDF fails to download (HTTP error, offline, timeout).
final class PaperPdfNetworkException extends PaperPdfException {
  /// Creates a [PaperPdfNetworkException].
  const PaperPdfNetworkException(
    super.message, {
    this.statusCode,
    this.likelyCorsError = false,
    super.cause,
    super.stackTrace,
  });

  /// HTTP status code, if available.
  final int? statusCode;

  /// Whether the failure resembles a browser CORS restriction on Flutter Web.
  final bool likelyCorsError;
}

/// Thrown when an operation or source type is unsupported on the current
/// platform (for example, `PaperPdfSource.file` on Flutter Web).
final class PaperPdfUnsupportedException extends PaperPdfException {
  /// Creates a [PaperPdfUnsupportedException].
  const PaperPdfUnsupportedException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

/// Thrown when an unexpected error occurs while opening or rendering a PDF.
final class PaperPdfUnknownException extends PaperPdfException {
  /// Creates a [PaperPdfUnknownException].
  const PaperPdfUnknownException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}
