import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

import '../helpers/fake_pdf_adapter.dart';

void main() {
  group('PdfPageCache', () {
    test(
      'evicts least-recently-used entries when byte budget is exceeded',
      () async {
        // Each 10x10 RGBA image uses 400 bytes. Budget fits 2 images (800 bytes).
        final cache = PdfPageCache(maxMemoryBytes: 800);
        const k1 = PdfCacheKey(
          pageNumber: 1,
          tier: PdfRenderTier.display,
          targetWidth: 10,
        );
        const k2 = PdfCacheKey(
          pageNumber: 2,
          tier: PdfRenderTier.display,
          targetWidth: 10,
        );
        const k3 = PdfCacheKey(
          pageNumber: 3,
          tier: PdfRenderTier.display,
          targetWidth: 10,
        );

        cache.put(k1, await makeTestImage());
        cache.put(k2, await makeTestImage());
        // Touch k1 so k2 becomes least-recently-used.
        expect(cache.get(k1), isNotNull);

        cache.put(k3, await makeTestImage());
        expect(cache.length, 2);
        expect(cache.get(k1), isNotNull);
        expect(cache.get(k2), isNull);
        expect(cache.get(k3), isNotNull);
        expect(cache.usedBytes, 800);
        cache.dispose();
      },
    );

    test(
      'defers image disposal while retained by an active animation frame',
      () async {
        final cache = PdfPageCache(maxMemoryBytes: 400);
        const k1 = PdfCacheKey(
          pageNumber: 1,
          tier: PdfRenderTier.display,
          targetWidth: 10,
        );
        const k2 = PdfCacheKey(
          pageNumber: 2,
          tier: PdfRenderTier.display,
          targetWidth: 10,
        );

        final entry1 = cache.put(k1, await makeTestImage());
        entry1.retain();

        // Inserting k2 evicts k1 from active cache, yet k1 MUST remain valid.
        cache.put(k2, await makeTestImage());
        expect(cache.get(k1), isNull);
        expect(entry1.isValid, isTrue);
        expect(cache.deferredBytes, 400);

        // Releasing last reference disposes k1 cleanly.
        entry1.release();
        expect(entry1.isValid, isFalse);
        expect(cache.deferredBytes, 0);
        cache.dispose();
      },
    );

    test('getBestForPage prefers sharper resolution tier', () async {
      final cache = PdfPageCache(maxMemoryBytes: 10000);
      const thumbKey = PdfCacheKey(
        pageNumber: 1,
        tier: PdfRenderTier.thumbnail,
        targetWidth: 10,
      );
      const fullKey = PdfCacheKey(
        pageNumber: 1,
        tier: PdfRenderTier.display,
        targetWidth: 20,
      );
      cache.put(thumbKey, await makeTestImage());
      cache.put(fullKey, await makeTestImage(width: 20, height: 20));

      final best = cache.getBestForPage(1);
      expect(best?.key, fullKey);
      cache.dispose();
    });
  });
}
