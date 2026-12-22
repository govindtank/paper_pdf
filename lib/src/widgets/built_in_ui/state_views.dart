import 'package:flutter/material.dart';

import '../../core/pdf_exceptions.dart';
import '../../engine/pdf_page_models.dart';

/// Default loading view displayed while a PDF opens or downloads.
class PaperPdfLoadingView extends StatelessWidget {
  /// Creates a [PaperPdfLoadingView].
  const PaperPdfLoadingView({super.key, this.progress});

  /// Optional download progress for network PDFs.
  final PaperPdfLoadProgress? progress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fraction = progress?.fraction;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 260),
        child: Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (fraction != null)
                  CircularProgressIndicator(value: fraction)
                else
                  const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  fraction != null
                      ? 'Loading PDF… ${(fraction * 100).round()}%'
                      : 'Preparing document…',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Default error view with contextual guidance (including Web CORS hint) and
/// a retry button.
class PaperPdfErrorView extends StatelessWidget {
  /// Creates a [PaperPdfErrorView].
  const PaperPdfErrorView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  /// Typed error explaining why the PDF failed to open.
  final PaperPdfException error;

  /// Callback to retry opening the document.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon = switch (error) {
      PaperPdfNetworkException() => Icons.wifi_off_rounded,
      PaperPdfPasswordException() => Icons.lock_rounded,
      PaperPdfUnsupportedException() => Icons.block_rounded,
      PaperPdfCorruptedException() => Icons.broken_image_rounded,
      PaperPdfUnknownException() => Icons.error_outline_rounded,
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 42, color: colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  'Unable to open PDF',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  error.message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Default prompt displayed when a PDF document requires a password.
class PaperPdfPasswordView extends StatefulWidget {
  /// Creates a [PaperPdfPasswordView].
  const PaperPdfPasswordView({
    super.key,
    required this.isWrongPassword,
    required this.onSubmit,
  });

  /// Whether a previous password attempt was rejected.
  final bool isWrongPassword;

  /// Invoked with the password entered by the user.
  final ValueChanged<String> onSubmit;

  @override
  State<PaperPdfPasswordView> createState() => _PaperPdfPasswordViewState();
}

class _PaperPdfPasswordViewState extends State<PaperPdfPasswordView> {
  final TextEditingController _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text;
    if (text.isEmpty) return;
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 38),
                const SizedBox(height: 12),
                Text(
                  'Password Protected PDF',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _controller,
                  obscureText: _obscure,
                  autofocus: true,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Document password',
                    errorText: widget.isWrongPassword
                        ? 'Incorrect password. Please try again.'
                        : null,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _submit, child: const Text('Unlock')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
