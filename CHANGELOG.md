## 1.0.1

- Expanded `pdfrx` dependency constraint to `">=2.2.24 <4.0.0"` and removed deprecated `dismissPdfiumWasmWarnings` argument for full `pdfrx` 2.x & 3.x compatibility.
- Fixed `return await source.loader();` lint warning inside `try` block in `pdfrx_adapter.dart` for improved pub.dev static analysis score.
- Upgraded README with modern layout, mobile-framed screenshots & animated page-curl GIF, live GitHub Pages demo link, and Support/Donation badges.
- Fixed Latin-1 em-dash rendering in the bundled example `sample_magazine.pdf` and shortened the example toolbar title to avoid truncation on narrow screens.

## 1.0.0

- Initial stable release of `paper_pdf`.
- Added PDFium-backed engine abstraction (`PdfDocumentAdapter` + `pdfrx` implementation) supporting Android, iOS, macOS, Windows, Linux, and Web (WASM).
- Added ref-counted, byte-budgeted LRU bitmap cache (`PdfPageCache`) and priority render scheduler (`PdfRenderScheduler`) with cancellation tokens and dual-tier progressive rendering.
- Added 6 built-in transition modes: interactive physics-based `pageCurl` (with real opposite-page reverse mapping in double-spread mode), `bookFlip3D`, `slide`, `fade`, `continuousScroll`, and `none`, plus custom `PaperPdfTransitionBuilder`.
- Added adaptive layouts (`single`, `doubleSpread`, `auto`) with `coverPageSingle`, mixed aspect ratio handling, and full LTR/RTL reading direction mirroring.
- Added reading color filter presets (`normal`, `sepia`, `warmNight`, `darkInvert`, `grayscale`, `highContrast`) and customizable `PaperFlipStyle` (page edges, hardcover boards, spine shadow, paper sheen, corner peek).
- Added full-text search with bounding-box highlights, hierarchical Table of Contents outline, reactive bookmarks with JSON hooks, clickable internal/external links, password prompt flow, typed errors with retry, keyboard shortcuts, mouse-wheel turning, pinch/double-tap zoom, and accessibility/reduced-motion support.
- Added optional Material 3 HUD controls and headless-first customization builders.
- Added runnable offline showcase `example/` app with bundled `sample_magazine.pdf`.
