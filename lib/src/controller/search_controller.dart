import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/pdf_document_adapter.dart';
import '../engine/pdf_page_models.dart';

/// Manages debounced asynchronous full-text search across a PDF document.
class PaperPdfSearchController extends ChangeNotifier {
  /// Creates a [PaperPdfSearchController].
  PaperPdfSearchController({
    this.debounceDuration = const Duration(milliseconds: 220),
  });

  /// Delay before executing a search after typing.
  final Duration debounceDuration;

  PdfDocumentAdapter? _adapter;
  Timer? _debounce;
  int _searchGeneration = 0;

  String _query = '';
  bool _caseSensitive = false;
  bool _isSearching = false;
  double _progress = 0.0;
  List<PaperPdfSearchMatch> _matches = const [];
  int _currentIndex = -1;

  /// Active search query.
  String get query => _query;

  /// Whether search matching is case-sensitive.
  bool get caseSensitive => _caseSensitive;

  /// Whether a document scan is currently in progress.
  bool get isSearching => _isSearching;

  /// Progress of the current search (`0.0..1.0`).
  double get progress => _progress;

  /// All matches discovered so far.
  List<PaperPdfSearchMatch> get matches => _matches;

  /// Zero-based index of the active match, or `-1` when none.
  int get currentIndex => _currentIndex;

  /// Active match, or `null` when there are no matches.
  PaperPdfSearchMatch? get currentMatch =>
      (_currentIndex >= 0 && _currentIndex < _matches.length)
      ? _matches[_currentIndex]
      : null;

  /// Callback invoked whenever the active match changes and the viewer should
  /// jump to its page.
  void Function(PaperPdfSearchMatch match)? onNavigateToMatch;

  /// Attaches a newly opened [PdfDocumentAdapter].
  void attachAdapter(PdfDocumentAdapter? adapter) {
    _adapter = adapter;
    clear();
  }

  /// Updates the search query and starts a debounced search.
  void search(String query, {bool? caseSensitive, bool immediate = false}) {
    _query = query;
    if (caseSensitive != null) {
      _caseSensitive = caseSensitive;
    }
    _debounce?.cancel();
    _searchGeneration++;

    if (query.trim().isEmpty || _adapter == null) {
      _matches = const [];
      _currentIndex = -1;
      _isSearching = false;
      _progress = 0.0;
      notifyListeners();
      return;
    }

    if (immediate) {
      unawaited(_runSearch(_searchGeneration, query, _caseSensitive));
    } else {
      _isSearching = true;
      notifyListeners();
      final gen = _searchGeneration;
      _debounce = Timer(debounceDuration, () {
        unawaited(_runSearch(gen, query, _caseSensitive));
      });
    }
  }

  /// Moves focus to the next match (wrapping around).
  PaperPdfSearchMatch? nextMatch() {
    if (_matches.isEmpty) return null;
    _currentIndex = (_currentIndex + 1) % _matches.length;
    final match = _matches[_currentIndex];
    notifyListeners();
    onNavigateToMatch?.call(match);
    return match;
  }

  /// Moves focus to the previous match (wrapping around).
  PaperPdfSearchMatch? previousMatch() {
    if (_matches.isEmpty) return null;
    _currentIndex = (_currentIndex - 1 + _matches.length) % _matches.length;
    final match = _matches[_currentIndex];
    notifyListeners();
    onNavigateToMatch?.call(match);
    return match;
  }

  /// Selects a specific match by zero-based [index].
  void selectMatch(int index) {
    if (index < 0 || index >= _matches.length) return;
    _currentIndex = index;
    final match = _matches[index];
    notifyListeners();
    onNavigateToMatch?.call(match);
  }

  /// Returns all matches belonging to 1-based [pageNumber].
  List<PaperPdfSearchMatch> matchesForPage(int pageNumber) {
    if (_matches.isEmpty) return const [];
    return _matches
        .where((m) => m.pageNumber == pageNumber)
        .toList(growable: false);
  }

  /// Clears active search query and results.
  void clear() {
    _debounce?.cancel();
    _searchGeneration++;
    _query = '';
    _matches = const [];
    _currentIndex = -1;
    _isSearching = false;
    _progress = 0.0;
    notifyListeners();
  }

  Future<void> _runSearch(
    int generation,
    String query,
    bool caseSensitive,
  ) async {
    final adapter = _adapter;
    if (adapter == null || adapter.isDisposed) return;

    _isSearching = true;
    _progress = 0.0;
    _matches = const [];
    _currentIndex = -1;
    notifyListeners();

    final collected = <PaperPdfSearchMatch>[];
    final total = adapter.pageCount;

    for (var page = 1; page <= total; page++) {
      if (generation != _searchGeneration || adapter.isDisposed) return;
      try {
        final pageMatches = await adapter.searchPage(
          page,
          query,
          caseSensitive: caseSensitive,
        );
        if (generation != _searchGeneration || adapter.isDisposed) return;
        if (pageMatches.isNotEmpty) {
          collected.addAll(pageMatches);
          _matches = List<PaperPdfSearchMatch>.unmodifiable(collected);
          if (_currentIndex == -1) {
            _currentIndex = 0;
            onNavigateToMatch?.call(collected.first);
          }
        }
      } catch (_) {
        // Skip unreadable pages without aborting the rest of the search.
      }
      _progress = total == 0 ? 1.0 : page / total;
      notifyListeners();
    }

    if (generation == _searchGeneration) {
      _isSearching = false;
      _progress = 1.0;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchGeneration++;
    super.dispose();
  }
}
