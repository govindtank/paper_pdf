import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paper_pdf/paper_pdf.dart';

import '../helpers/fake_pdf_adapter.dart';

void main() {
  Widget wrapViewer(Widget child, {Size size = const Size(420, 800)}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size),
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('loads custom PDF source and navigates across pages', (
    tester,
  ) async {
    final controller = PaperPdfController(
      initialLayoutMode: PaperPdfLayoutMode.single,
    );
    final adapter = FakePdfDocumentAdapter(
      pageCount: 5,
      outline: const [PaperPdfOutlineItem(title: 'Intro', pageNumber: 1)],
    );
    int? loadedPages;
    final visited = <int>[];

    await tester.pumpWidget(
      wrapViewer(
        PaperPdfViewer(
          source: PaperPdfSource.custom(() async => adapter, cacheKey: 't1'),
          controller: controller,
          toolbarConfig: const PaperPdfToolbarConfig(autoHideDelay: null),
          onDocumentLoaded: (count) => loadedPages = count,
          onPageChanged: visited.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loadedPages, 5);
    expect(controller.loadState, PaperPdfLoadState.loaded);
    expect(controller.pageCount, 5);
    expect(controller.currentPage, 1);
    expect(find.text('1 / 5'), findsOneWidget);

    controller.nextPage();
    await tester.pumpAndSettle();
    expect(controller.currentPage, 2);
    expect(visited, contains(2));
    expect(find.text('2 / 5'), findsOneWidget);

    controller.jumpToPage(5);
    await tester.pumpAndSettle();
    expect(controller.currentPage, 5);
    expect(controller.canGoNext, isFalse);

    controller.dispose();
  });

  testWidgets('handles password-protected PDF prompt and retry', (
    tester,
  ) async {
    var attempts = 0;
    final controller = PaperPdfController();

    await tester.pumpWidget(
      wrapViewer(
        PaperPdfViewer(
          source: PaperPdfSource.custom(() async {
            attempts++;
            if (attempts == 1) {
              throw const PaperPdfPasswordException('Password required');
            }
            return FakePdfDocumentAdapter(pageCount: 3);
          }),
          controller: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.loadState, PaperPdfLoadState.passwordRequired);
    expect(find.text('Password Protected PDF'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(controller.loadState, PaperPdfLoadState.loaded);
    expect(controller.pageCount, 3);
    controller.dispose();
  });

  testWidgets('shows error view and recovers via retry', (tester) async {
    var shouldFail = true;
    final controller = PaperPdfController();

    await tester.pumpWidget(
      wrapViewer(
        PaperPdfViewer(
          source: PaperPdfSource.custom(() async {
            if (shouldFail) {
              throw const PaperPdfNetworkException(
                'Network down',
                likelyCorsError: true,
              );
            }
            return FakePdfDocumentAdapter(pageCount: 2);
          }),
          controller: controller,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(controller.loadState, PaperPdfLoadState.error);
    expect(find.text('Unable to open PDF'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(controller.loadState, PaperPdfLoadState.loaded);
    controller.dispose();
  });

  testWidgets('switches live between all animation modes and RTL', (
    tester,
  ) async {
    final controller = PaperPdfController(
      initialLayoutMode: PaperPdfLayoutMode.single,
    );
    final adapter = FakePdfDocumentAdapter(pageCount: 4);

    await tester.pumpWidget(
      wrapViewer(
        PaperPdfViewer(
          source: PaperPdfSource.custom(() async => adapter, cacheKey: 'modes'),
          controller: controller,
          toolbarConfig: const PaperPdfToolbarConfig(autoHideDelay: null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final mode in PaperPdfAnimationMode.values) {
      controller.setAnimationMode(mode);
      await tester.pumpAndSettle();
      if (mode != PaperPdfAnimationMode.continuousScroll) {
        controller.nextPage();
        await tester.pumpAndSettle();
        controller.previousPage();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }

    controller.setReadingDirection(PaperPdfReadingDirection.rtl);
    controller.setAnimationMode(PaperPdfAnimationMode.pageCurl);
    await tester.pumpAndSettle();
    controller.nextPage();
    await tester.pumpAndSettle();
    expect(controller.currentPage, 2);
    controller.dispose();
  });

  testWidgets('full-text search locates match and navigates to target page', (
    tester,
  ) async {
    final controller = PaperPdfController(
      initialAnimationMode: PaperPdfAnimationMode.none,
      initialLayoutMode: PaperPdfLayoutMode.single,
    );
    final adapter = FakePdfDocumentAdapter(
      pageCount: 4,
      pageTexts: const {
        1: 'Cover page',
        2: 'Chapter one overview',
        3: 'The magic keyword lives here',
        4: 'Conclusion',
      },
    );

    await tester.pumpWidget(
      wrapViewer(
        PaperPdfViewer(
          source: PaperPdfSource.custom(
            () async => adapter,
            cacheKey: 'search',
          ),
          controller: controller,
          toolbarConfig: const PaperPdfToolbarConfig(autoHideDelay: null),
        ),
      ),
    );
    await tester.pumpAndSettle();

    controller.searchController.search('magic', immediate: true);
    await tester.pumpAndSettle();

    expect(controller.searchController.matches.length, 1);
    expect(controller.currentPage, 3);
    controller.dispose();
  });
}
