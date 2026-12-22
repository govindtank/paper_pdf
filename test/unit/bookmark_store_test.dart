import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

void main() {
  group('PaperBookmarkStore', () {
    test('toggles, sorts, serializes, and notifies listeners', () {
      var changes = 0;
      List<PaperPdfBookmark> latest = const [];
      final store = PaperBookmarkStore(
        onChanged: (items) {
          changes++;
          latest = items;
        },
      );

      expect(store.toggle(5, label: 'Chapter 2'), isTrue);
      expect(store.toggle(2, label: 'Intro'), isTrue);
      expect(changes, 2);
      expect(latest.map((b) => b.pageNumber).toList(), [2, 5]);

      final roundTripped = PaperPdfBookmark.fromJson(latest.first.toJson());
      expect(roundTripped.pageNumber, 2);
      expect(roundTripped.label, 'Intro');

      expect(store.toggle(5), isFalse);
      expect(store.isBookmarked(5), isFalse);
      expect(store.bookmarks.length, 1);
      store.dispose();
    });
  });
}
