import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

void main() {
  const sheet = Rect.fromLTWH(0, 0, 300, 420);

  group('CurlGeometry', () {
    test('flat drag near corner yields zero progress and intact sheet', () {
      final geo = CurlGeometry.compute(
        sheetRect: sheet,
        isFromRight: true,
        isFromBottom: true,
        rawDrag: sheet.bottomRight,
      );
      expect(geo.progress, 0.0);
      expect(geo.remainingPolygon.length, 4);
      expect(geo.revealedPolygon, isEmpty);
      expect(geo.backPolygon, isEmpty);
    });

    test('mid-curl from right splits sheet into valid non-empty polygons', () {
      final drag = CurlGeometry.progressToDragPoint(
        sheetRect: sheet,
        progress: 0.45,
        isFromRight: true,
        isFromBottom: true,
      );
      final geo = CurlGeometry.compute(
        sheetRect: sheet,
        isFromRight: true,
        isFromBottom: true,
        rawDrag: drag,
      );
      expect(geo.progress, greaterThan(0.1));
      expect(geo.progress, lessThan(0.95));
      expect(geo.remainingPolygon.length, greaterThanOrEqualTo(3));
      expect(geo.revealedPolygon.length, greaterThanOrEqualTo(3));
      expect(geo.backPolygon.length, geo.revealedPolygon.length);
      for (final p in [...geo.remainingPolygon, ...geo.revealedPolygon]) {
        expect(p.dx.isFinite, isTrue);
        expect(p.dy.isFinite, isTrue);
      }
    });

    test('RTL curl from left corner produces valid finite geometry', () {
      final drag = CurlGeometry.progressToDragPoint(
        sheetRect: sheet,
        progress: 0.5,
        isFromRight: false,
        isFromBottom: true,
      );
      final geo = CurlGeometry.compute(
        sheetRect: sheet,
        isFromRight: false,
        isFromBottom: true,
        rawDrag: drag,
      );
      expect(geo.isFromRight, isFalse);
      expect(geo.progress, greaterThan(0.1));
      expect(geo.backPolygon.length, greaterThanOrEqualTo(3));
    });

    test(
      'extreme drag respects hinge radius clamp (paper never stretches)',
      () {
        final geo = CurlGeometry.compute(
          sheetRect: sheet,
          isFromRight: true,
          isFromBottom: true,
          rawDrag: const Offset(-2000, -1000),
        );
        final anchorHinge = sheet.bottomLeft;
        expect(
          (geo.dragPoint - anchorHinge).distance,
          lessThanOrEqualTo(sheet.width + 0.01),
        );
      },
    );

    test(
      'reflection is an involution (reflecting twice returns original point)',
      () {
        const point = Offset(260, 340);
        const linePt = Offset(180, 220);
        const normal = Offset(0.8, 0.6);
        final once = CurlGeometry.reflectPointAcrossLine(point, linePt, normal);
        final twice = CurlGeometry.reflectPointAcrossLine(once, linePt, normal);
        expect(twice.dx, closeTo(point.dx, 0.001));
        expect(twice.dy, closeTo(point.dy, 0.001));
      },
    );
  });
}
