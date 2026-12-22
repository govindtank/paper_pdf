import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

void main() {
  group('SpreadCalculator', () {
    test('single mode maps every page to its own spread', () {
      final calc = SpreadCalculator(
        pageCount: 5,
        isDoubleSpread: false,
        readingDirection: PaperPdfReadingDirection.ltr,
      );
      expect(calc.spreadCount, 5);
      for (var p = 1; p <= 5; p++) {
        expect(calc.spreadIndexForPage(p), p - 1);
        expect(calc.spreadAt(p - 1).pages, [p]);
      }
    });

    test(
      'LTR double spread with solo cover pairs pages like a physical book',
      () {
        final calc = SpreadCalculator(
          pageCount: 6,
          isDoubleSpread: true,
          readingDirection: PaperPdfReadingDirection.ltr,
        );
        expect(calc.spreadCount, 4);
        // Cover solo on right.
        expect(calc.spreadAt(0).leftPage, isNull);
        expect(calc.spreadAt(0).rightPage, 1);
        // Inside spreads: [2, 3], [4, 5], back cover [6, null].
        expect(calc.spreadAt(1).pages, [2, 3]);
        expect(calc.spreadAt(1).leftPage, 2);
        expect(calc.spreadAt(1).rightPage, 3);
        expect(calc.spreadAt(2).pages, [4, 5]);
        expect(calc.spreadAt(3).leftPage, 6);
        expect(calc.spreadAt(3).rightPage, isNull);
        expect(calc.spreadIndexForPage(4), 2);
      },
    );

    test('RTL double spread mirrors cover and page order', () {
      final calc = SpreadCalculator(
        pageCount: 6,
        isDoubleSpread: true,
        readingDirection: PaperPdfReadingDirection.rtl,
      );
      expect(calc.spreadCount, 4);
      // Cover solo on left in RTL.
      expect(calc.spreadAt(0).leftPage, 1);
      expect(calc.spreadAt(0).rightPage, isNull);
      // Inside spread reads right-to-left: page 2 on right, page 3 on left.
      expect(calc.spreadAt(1).rightPage, 2);
      expect(calc.spreadAt(1).leftPage, 3);
      expect(calc.spreadAt(1).primaryPage(PaperPdfReadingDirection.rtl), 2);
      // Back cover sits on right.
      expect(calc.spreadAt(3).rightPage, 6);
      expect(calc.spreadAt(3).leftPage, isNull);
    });

    test('double spread without solo cover pairs from page 1', () {
      final calc = SpreadCalculator(
        pageCount: 4,
        isDoubleSpread: true,
        readingDirection: PaperPdfReadingDirection.ltr,
        coverPageSingle: false,
      );
      expect(calc.spreadCount, 2);
      expect(calc.spreadAt(0).pages, [1, 2]);
      expect(calc.spreadAt(1).pages, [3, 4]);
    });

    test('handles mixed portrait and landscape aspect ratios cleanly', () {
      final calc = SpreadCalculator(
        pageCount: 2,
        isDoubleSpread: true,
        readingDirection: PaperPdfReadingDirection.ltr,
        coverPageSingle: false,
      );
      final pages = [
        const PaperPdfPageInfo(pageNumber: 1, width: 600, height: 800),
        const PaperPdfPageInfo(pageNumber: 2, width: 1000, height: 800),
      ];
      final slots = calc
          .spreadAt(0)
          .computeSlotRects(
            availableSize: const Size(1000, 600),
            pageInfos: pages,
            fitMode: PaperPdfFitMode.contain,
          );
      expect(slots.leftRect, isNotNull);
      expect(slots.rightRect, isNotNull);
      expect(slots.leftRect!.height, closeTo(slots.rightRect!.height, 0.01));
      expect(slots.rightRect!.width, greaterThan(slots.leftRect!.width));
      expect(slots.bookRect.width, lessThanOrEqualTo(1000.01));
      expect(slots.bookRect.height, lessThanOrEqualTo(600.01));
    });

    test('auto layout resolves cleanly around breakpoint', () {
      expect(
        SpreadCalculator.resolveDoubleSpread(
          layoutMode: PaperPdfLayoutMode.auto,
          viewportWidth: 600,
          breakpoint: 720,
        ),
        isFalse,
      );
      expect(
        SpreadCalculator.resolveDoubleSpread(
          layoutMode: PaperPdfLayoutMode.auto,
          viewportWidth: 900,
          breakpoint: 720,
        ),
        isTrue,
      );
    });
  });
}
