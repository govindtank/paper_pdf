import 'package:flutter/foundation.dart';

/// Reactive bookmark entry for a PDF page.
@immutable
class PaperPdfBookmark {
  /// Creates a [PaperPdfBookmark].
  const PaperPdfBookmark({
    required this.pageNumber,
    this.label,
    required this.createdAt,
  });

  /// 1-based page number.
  final int pageNumber;

  /// Optional custom label shown in the bookmark list.
  final String? label;

  /// Timestamp when the bookmark was created.
  final DateTime createdAt;

  /// Serializes this bookmark into a JSON-compatible map.
  Map<String, Object?> toJson() => <String, Object?>{
    'pageNumber': pageNumber,
    'label': label,
    'createdAt': createdAt.toIso8601String(),
  };

  /// Deserializes a bookmark from a JSON-compatible map.
  factory PaperPdfBookmark.fromJson(Map<String, Object?> json) {
    final page = json['pageNumber'];
    final createdRaw = json['createdAt'];
    return PaperPdfBookmark(
      pageNumber: page is int ? page : int.tryParse('$page') ?? 1,
      label: json['label'] as String?,
      createdAt: createdRaw is String
          ? (DateTime.tryParse(createdRaw) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

/// Optional persistence callback pair so apps can back bookmarks with
/// `SharedPreferences`, Hive, SQLite, or a remote API without adding plugin
/// dependencies to `paper_pdf`.
typedef PaperBookmarkChangedCallback =
    void Function(List<PaperPdfBookmark> bookmarks);

/// In-memory reactive store for page bookmarks.
class PaperBookmarkStore extends ChangeNotifier {
  /// Creates a [PaperBookmarkStore], optionally seeded with [initialBookmarks].
  PaperBookmarkStore({
    List<PaperPdfBookmark> initialBookmarks = const [],
    this.onChanged,
  }) {
    for (final b in initialBookmarks) {
      _bookmarks[b.pageNumber] = b;
    }
  }

  /// Optional listener invoked whenever bookmarks change (ideal for persistence).
  final PaperBookmarkChangedCallback? onChanged;

  final Map<int, PaperPdfBookmark> _bookmarks = <int, PaperPdfBookmark>{};

  /// Sorted unmodifiable list of current bookmarks.
  List<PaperPdfBookmark> get bookmarks {
    final sorted = _bookmarks.values.toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    return List<PaperPdfBookmark>.unmodifiable(sorted);
  }

  /// Whether [pageNumber] (1-based) is bookmarked.
  bool isBookmarked(int pageNumber) => _bookmarks.containsKey(pageNumber);

  /// Toggles bookmark state for [pageNumber] and returns the new state.
  bool toggle(int pageNumber, {String? label}) {
    final added = !_bookmarks.containsKey(pageNumber);
    if (added) {
      _bookmarks[pageNumber] = PaperPdfBookmark(
        pageNumber: pageNumber,
        label: label,
        createdAt: DateTime.now(),
      );
    } else {
      _bookmarks.remove(pageNumber);
    }
    _emit();
    return added;
  }

  /// Adds or replaces a bookmark for [pageNumber].
  void add(int pageNumber, {String? label}) {
    _bookmarks[pageNumber] = PaperPdfBookmark(
      pageNumber: pageNumber,
      label: label,
      createdAt: DateTime.now(),
    );
    _emit();
  }

  /// Removes a bookmark for [pageNumber], if present.
  void remove(int pageNumber) {
    if (_bookmarks.remove(pageNumber) != null) {
      _emit();
    }
  }

  /// Removes all bookmarks.
  void clear() {
    if (_bookmarks.isEmpty) return;
    _bookmarks.clear();
    _emit();
  }

  /// Replaces the entire bookmark set (for example, after loading from disk).
  void replaceAll(List<PaperPdfBookmark> next) {
    _bookmarks
      ..clear()
      ..addEntries(next.map((b) => MapEntry(b.pageNumber, b)));
    _emit();
  }

  void _emit() {
    notifyListeners();
    onChanged?.call(bookmarks);
  }
}
