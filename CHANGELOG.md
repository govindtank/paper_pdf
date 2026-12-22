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
