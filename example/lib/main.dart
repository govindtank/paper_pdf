import 'package:flutter/material.dart';
import 'package:paper_pdf/paper_pdf.dart';

void main() {
  runApp(const PaperPdfExampleApp());
}

/// Interactive showcase demonstrating every transition mode, spread layout,
/// reading direction, color filter, and customization option in `paper_pdf`.
class PaperPdfExampleApp extends StatelessWidget {
  /// Creates a [PaperPdfExampleApp].
  const PaperPdfExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'paper_pdf Showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF4C6EF5),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF748FFC),
        brightness: Brightness.dark,
      ),
      home: const ShowcaseHomePage(),
    );
  }
}

/// Primary interactive showcase page.
class ShowcaseHomePage extends StatefulWidget {
  /// Creates a [ShowcaseHomePage].
  const ShowcaseHomePage({super.key});

  @override
  State<ShowcaseHomePage> createState() => _ShowcaseHomePageState();
}

class _ShowcaseHomePageState extends State<ShowcaseHomePage> {
  late final PaperPdfController _controller = PaperPdfController();

  PaperPdfSource _source = const PaperPdfSource.asset(
    'assets/sample_magazine.pdf',
  );
  bool _darkStudio = false;
  bool _hardCover = false;
  bool _showPageEdges = true;
  bool _headlessMode = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  PaperPdfTheme get _activeTheme {
    final base = _darkStudio ? PaperPdfTheme.dark() : const PaperPdfTheme();
    return base.copyWith(
      flipStyle: base.flipStyle.copyWith(
        hardCover: _hardCover,
        showPageEdges: _showPageEdges,
        showCornerPeek: true,
      ),
    );
  }

  void _promptOpenUrl() {
    final urlController = TextEditingController();
    final proxyController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Open Remote PDF'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: 'PDF URL',
                hintText: 'https://example.com/book.pdf',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: proxyController,
              decoration: const InputDecoration(
                labelText: 'Optional Web CORS Proxy URL',
                hintText: 'https://proxy.example.com/?url={url}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final url = urlController.text.trim();
              if (url.isNotEmpty) {
                final proxy = proxyController.text.trim();
                setState(() {
                  _source = PaperPdfSource.network(
                    url,
                    corsProxyUrl: proxy.isEmpty ? null : proxy,
                  );
                });
              }
              Navigator.of(context).pop();
            },
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  void _openPlaygroundControls() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Book & Chrome Studio',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Dark studio backdrop'),
                  value: _darkStudio,
                  onChanged: (v) {
                    setModalState(() => _darkStudio = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hardcover board style'),
                  value: _hardCover,
                  onChanged: (v) {
                    setModalState(() => _hardCover = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Stacked page edges'),
                  value: _showPageEdges,
                  onChanged: (v) {
                    setModalState(() => _showPageEdges = v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Headless mode (hide default chrome)'),
                  value: _headlessMode,
                  onChanged: (v) {
                    setModalState(() => _headlessMode = v);
                    setState(() {});
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _promptOpenUrl();
                      },
                      icon: const Icon(Icons.link_rounded),
                      label: const Text('Load URL'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        setState(() {
                          _source = const PaperPdfSource.asset(
                            'assets/sample_magazine.pdf',
                          );
                        });
                      },
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Reset Sample'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperPdfViewer(
        source: _source,
        controller: _controller,
        theme: _activeTheme,
        showDefaultControls: !_headlessMode,
        toolbarConfig: const PaperPdfToolbarConfig(
          title: 'paper_pdf Editorial Issue #1',
          autoHideDelay: null,
        ),
        onLinkTap: (link) {
          if (link.isInternal && link.destinationPageNumber != null) {
            _controller.animateToPage(link.destinationPageNumber!);
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('External link tapped: ${link.url}')),
          );
        },
        pageOverlayBuilder: (context, pageNumber, _) {
          return Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: IgnorePointer(
                child: Text(
                  '#$pageNumber',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.black.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 58),
        child: FloatingActionButton.small(
          tooltip: 'Book & Chrome Studio',
          onPressed: _openPlaygroundControls,
          child: const Icon(Icons.auto_awesome_rounded),
        ),
      ),
    );
  }
}
