import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

import '../helpers/fake_pdf_adapter.dart';

void main() {
  group('PdfRenderScheduler', () {
    test(
      'respects maxConcurrentRenders and deduplicates identical requests',
      () async {
        final adapter = FakePdfDocumentAdapter(
          renderDelay: const Duration(milliseconds: 25),
        );
        final cache = PdfPageCache(maxMemoryBytes: 16 * 1024 * 1024);
        final scheduler = PdfRenderScheduler(adapter: adapter, cache: cache);

        final dupA = scheduler.request(
          pageNumber: 1,
          targetWidth: 128,
          tier: PdfRenderTier.display,
          priority: PdfRenderPriority.visible,
        );
        final dupB = scheduler.request(
          pageNumber: 1,
          targetWidth: 128,
          tier: PdfRenderTier.display,
          priority: PdfRenderPriority.visible,
        );
        final p2 = scheduler.request(
          pageNumber: 2,
          targetWidth: 128,
          tier: PdfRenderTier.display,
          priority: PdfRenderPriority.adjacent,
        );
        final p3 = scheduler.request(
          pageNumber: 3,
          targetWidth: 128,
          tier: PdfRenderTier.display,
          priority: PdfRenderPriority.adjacent,
        );

        final results = await Future.wait([dupA, dupB, p2, p3]);
        expect(results.every((e) => e != null), isTrue);
        expect(identical(results[0], results[1]), isTrue);
        expect(adapter.maxSimultaneousRenders, lessThanOrEqualTo(2));
        expect(adapter.renderedPages.where((p) => p == 1).length, 1);

        scheduler.dispose();
        cache.dispose();
        await adapter.dispose();
      },
    );

    test('cancelOutside drops queued jobs outside keepPages', () async {
      final adapter = FakePdfDocumentAdapter(
        pageCount: 10,
        renderDelay: const Duration(milliseconds: 40),
      );
      final cache = PdfPageCache(maxMemoryBytes: 16 * 1024 * 1024);
      final scheduler = PdfRenderScheduler(
        adapter: adapter,
        cache: cache,
        maxConcurrentRenders: 1,
      );

      final f1 = scheduler.request(
        pageNumber: 1,
        targetWidth: 128,
        tier: PdfRenderTier.display,
        priority: PdfRenderPriority.visible,
      );
      final fFar = scheduler.request(
        pageNumber: 9,
        targetWidth: 128,
        tier: PdfRenderTier.display,
        priority: PdfRenderPriority.preloadThumbnail,
      );

      scheduler.cancelOutside({1, 2});
      expect(await fFar, isNull);
      expect(await f1, isNotNull);

      scheduler.dispose();
      cache.dispose();
      await adapter.dispose();
    });
  });
}
