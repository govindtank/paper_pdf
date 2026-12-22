# paper_pdf

<p align="center">
  <a href="https://pub.dev/packages/paper_pdf"><img src="https://img.shields.io/pub/v/paper_pdf.svg?style=flat-square&color=00E676" alt="Pub Version"></a>
  <a href="https://pub.dev/packages/paper_pdf/score"><img src="https://img.shields.io/pub/points/paper_pdf?style=flat-square&color=00B0FF" alt="Pub Points"></a>
  <a href="https://github.com/govindtank/paper_pdf"><img src="https://img.shields.io/badge/platform-android%20%7C%20ios%20%7C%20web%20%7C%20macos%20%7C%20windows%20%7C%20linux-blue?style=flat-square" alt="Platform"></a>
  <a href="https://github.com/govindtank/paper_pdf/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square" alt="License"></a>
  <a href="https://buymeacoffee.com/govindtanko"><img src="https://img.shields.io/badge/Donate-Buy%20Me%20A%20Coffee-yellow.svg?style=flat-square&logo=buymeacoffee" alt="Buy Me A Coffee"></a>
  <a href="https://github.com/sponsors/govindtank"><img src="https://img.shields.io/badge/Sponsor-GitHub-ea4aaa.svg?style=flat-square&logo=githubsponsors" alt="GitHub Sponsors"></a>
</p>

A production-grade, highly customizable **Flutter PDF viewer** featuring interactive **physics-based page curl**, **3D spine-hinged book flip**, slide/fade/scroll modes, adaptive double-page spreads, **LTR & RTL reading directions**, full-text search, Table of Contents outline, bookmarks, links, reading color filters, and **ref-counted memory safety**.

Built on top of [`pdfrx`](https://pub.dev/packages/pdfrx) (**PDFium**) behind an abstract `PdfDocumentAdapter`, giving fast, consistent rendering across **Android, iOS, macOS, Windows, Linux, and Web (WASM)** — while keeping the transition, layout, caching, and UI layers pure Dart/Flutter and fully testable without native binaries.

---

## Why `paper_pdf`?

Most PDF flipbook packages stop at a single visual effect and struggle in production apps with disposed-image crashes, gesture conflicts, huge memory usage, or locked-down toolbars. `paper_pdf` is engineered around reliability and flexibility:

- **Zero-crash memory pipeline:** Byte-budgeted, **reference-counted LRU bitmap cache** (`PdfPageCache`) defers `ui.Image.dispose()` until every active curl/flip painter releases its frame — eliminating mid-animation disposed-image crashes on large PDFs.
- **Dual-tier progressive rendering & cancellation:** Instant low-res thumbnails during fast flinging cross-fade to crisp DPR-aware renders. `PdfRenderScheduler` enforces concurrency limits, deduplicates jobs, and cancels stale off-screen work automatically.
- **Real physical book turns:** Double-spread curl and 3D flip modes map the **actual opposite page** onto the reverse/underside of the turning leaf — not just a mirrored blur.
- **Pure `Canvas` / `ui.Image` animations:** Avoids fragile `RepaintBoundary` widget snapshots during curl frames for smooth 60/120 FPS performance.
- **Headless-first or plug-and-play:** Use the built-in Material 3 HUD (toolbar, filmstrip thumbnails, outline/bookmarks drawer, search bar, live settings sheet) **or** pass `showDefaultControls: false` and build your own UI with `PaperPdfController`.
- **Zero dependency bloat:** Only `flutter`, `meta`, and `pdfrx`. External link launching, sound effects, and bookmark persistence use clean callbacks/adapters.

---

## Feature Matrix

### Page-Flipping & Transition Modes (`PaperPdfAnimationMode`)

| Mode | Description | Best For |
| :--- | :--- | :--- |
| `pageCurl` *(default)* | Interactive corner/edge drag cylinder curl with dynamic crease shadows, specular paper sheen, underside rendering, and velocity-aware spring snap. | Books, magazines, brochures, catalogs |
| `bookFlip3D` | 3D perspective leaf rotation around the center spine with front/back face swap at 90° and dynamic ambient lighting. | Flipbooks, lookbooks, portfolios |
| `slide` | Smooth horizontal or vertical carousel with momentum snapping. | Reports, slide decks |
| `fade` | Editorial cross-fade dissolve with subtle scale settle. | Minimal readers |
| `continuousScroll` | Classic seamless vertical or horizontal reader handling mixed page sizes. | Long technical docs, contracts |
| `none` | Instant page switch (also applied automatically for system reduced-motion). | Accessibility & maximum speed |
| Custom | Supply `transitionBuilder` driven by normalized turn progress `0.0 → 1.0`. | Branded transitions |

### Layout, Input & Reading Experience
- **Adaptive layouts:** `single`, `doubleSpread`, and `auto` (responsive breakpoint preserving current page).
- **Solo cover page:** `coverPageSingle` displays page 1 alone in spread mode like a real book.
- **LTR & RTL reading directions:** Mirrors spine side, curl drag origins, tap zones, arrow keys, spread pairing, and progress slider (ideal for Arabic, Hebrew, Persian, and manga).
- **Mixed page sizes & rotations:** Aspect-preserving slot calculation for portrait + landscape spreads.
- **Visual reading filters:** `normal`, `sepia`, `warmNight`, `darkInvert`, `grayscale`, `highContrast`, plus arbitrary `ColorFilter`.
- **Book realism (`PaperFlipStyle`):** Stacked page edges (`showPageEdges`), hardcover boards (`hardCover`), dynamic spine shadow, fold gloss, corner peek hint on desktop/web hover, reverse ink bleed.
- **Interactive capabilities:** Full-text search with bounding-box highlights, hierarchical Table of Contents (Outline), internal & external clickable PDF links, lazy filmstrip thumbnail scrubber, reactive bookmarks with JSON persistence hooks, password-protected PDF prompts, typed error recovery & retry.
- **Zoom & desktop ergonomics:** Pinch-to-zoom, double-tap zoom toggle, `Ctrl/Cmd + scroll` zoom, mouse-wheel page turning, RTL-aware keyboard shortcuts (`ArrowLeft`/`ArrowRight`, `PageUp`/`PageDown`, `Home`/`End`, `Ctrl/Cmd+F`, `Esc`).
- **Accessibility:** Semantic labels, screen-reader page announcements, and automatic reduced-motion fallback (`respectReducedMotion`).

---

## Platform Support & Requirements

`paper_pdf` supports all 6 Flutter platforms via `pdfrx`:

| Platform | Minimum Requirement |
| :--- | :--- |
| **Flutter / Dart** | Flutter `>=3.35.1`, Dart `>=3.9.0 <4.0.0` |
| **Android** | Android API 21+ (standard Flutter requirement) |
| **iOS** | iOS 15+ (`pdfrx` / PDFium requirement) |
| **macOS** | macOS 12+ (`pdfrx` / PDFium requirement) |
| **Windows** | Windows 10+ |
| **Linux** | Desktop Linux (x64 / arm64) |
| **Web** | Modern browsers with WebAssembly (WASM) — see [Web WASM & CORS setup](https://github.com/govindtank/paper_pdf/blob/main/doc/web_cors_and_wasm.md) |

---

## Installation

```yaml
dependencies:
  paper_pdf: ^1.0.0
```

Then run:

```bash
flutter pub get
```

---

## Quick Start

### 1. Asset PDF (Out-of-the-Box Material 3 Reader)

```dart
import 'package:flutter/material.dart';
import 'package:paper_pdf/paper_pdf.dart';

class BookReaderPage extends StatelessWidget {
  const BookReaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PaperPdfViewer.asset(
        'assets/sample_magazine.pdf',
        toolbarConfig: const PaperPdfToolbarConfig(
          title: 'My Magazine',
        ),
        onExternalLinkTap: (uri) {
          // Open using url_launcher or your preferred handler.
          debugPrint('Link tapped: $uri');
        },
      ),
    );
  }
}
```

### 2. Network PDF with Web CORS Proxy Support

```dart
PaperPdfViewer.network(
  'https://example.com/catalog.pdf',
  headers: const {'Authorization': 'Bearer <token>'},
  // Optional proxy for browsers blocking cross-origin PDF fetches:
  corsProxyUrl: 'https://your-cors-proxy.example.com/?url={url}',
);
```

### 3. Local File or In-Memory Bytes

```dart
// Local file (Android, iOS, macOS, Windows, Linux)
PaperPdfViewer(
  source: PaperPdfSource.file('/path/to/document.pdf'),
);

// In-memory bytes (works on ALL platforms including Web)
PaperPdfViewer(
  source: PaperPdfSource.bytes(pdfUint8List, cacheKey: 'invoice-42'),
);
```

---

## Customization Guide

### Controlling Modes & Reading Settings Programmatically

```dart
final controller = PaperPdfController(
  initialAnimationMode: PaperPdfAnimationMode.pageCurl,
  initialLayoutMode: PaperPdfLayoutMode.auto,
  initialReadingDirection: PaperPdfReadingDirection.ltr,
  initialColorFilter: PaperPdfColorFilterPreset.sepia,
  initialCoverPageSingle: true,
);

// Change at runtime with instant live updates:
controller.setAnimationMode(PaperPdfAnimationMode.bookFlip3D);
controller.setLayoutMode(PaperPdfLayoutMode.doubleSpread);
controller.setReadingDirection(PaperPdfReadingDirection.rtl);
controller.setColorFilterPreset(PaperPdfColorFilterPreset.darkInvert);

// Navigation & zoom:
controller.animateToPage(4);
controller.nextPage();
controller.setZoom(2.0);
controller.resetZoom();

// Search:
controller.searchController.search('chapter');
controller.searchController.nextMatch();

// Bookmarks (with optional persistence hook):
final bookmarks = PaperBookmarkStore(
  onChanged: (items) {
    final json = items.map((b) => b.toJson()).toList();
    // Save json to SharedPreferences / Hive / backend
  },
);
```

### Styling Paper Physics, Hardcover & Dark Studio Theme

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/book.pdf'),
  controller: controller,
  theme: PaperPdfTheme.dark().copyWith(
    pageElevation: 20,
    flipStyle: const PaperFlipStyle(
      duration: Duration(milliseconds: 600),
      shadowIntensity: 0.48,
      paperGlossOpacity: 0.28,
      showPageEdges: true,
      maxEdgeThickness: 16,
      hardCover: true,
      hardCoverColor: Color(0xFF1F2A3A),
      showCornerPeek: true,
      showBacksideContent: true,
      backsideOpacity: 0.14,
    ),
  ),
  // Zero-bloat sound / analytics hooks:
  onCornerGrab: () => playPaperRustleSound(),
  onFlipComplete: (page) => analytics.logPageView(page),
);
```

### Headless Mode (Custom Toolbar & Overlays)

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/book.pdf'),
  controller: controller,
  showDefaultControls: false,
  toolbarBuilder: (context, ctrl) => ListenableBuilder(
    listenable: ctrl,
    builder: (_, __) => SafeArea(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: ctrl.previousPage,
            icon: const Icon(Icons.arrow_back),
          ),
          Text('Page ${ctrl.currentPage} of ${ctrl.pageCount}'),
          IconButton(
            onPressed: ctrl.nextPage,
            icon: const Icon(Icons.arrow_forward),
          ),
        ],
      ),
    ),
  ),
  pageOverlayBuilder: (context, pageNumber, pageSize) => IgnorePointer(
    child: Center(
      child: Opacity(
        opacity: 0.08,
        child: Text('CONFIDENTIAL • p.$pageNumber'),
      ),
    ),
  ),
);
```

### Custom Page Transition Builder

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/book.pdf'),
  transitionBuilder: (context, t) {
    return Stack(
      children: [
        t.currentSpreadWidget,
        Transform.scale(
          scale: 0.85 + 0.15 * t.progress,
          child: Opacity(opacity: t.progress, child: t.targetSpreadWidget),
        ),
      ],
    );
  },
);
```

---

## Tuning Memory & Rendering Performance

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/large_manual.pdf'),
  cacheConfig: const PaperPdfCacheConfig(
    maxMemoryBytes: 64 * 1024 * 1024, // 64 MB budget for low-end devices
    thumbnailWidth: 220,
    maxRenderWidth: 2048,
    maxConcurrentRenders: 2,
    preloadRadius: 2,
  ),
);
```

---

## Running the Showcase Example

An offline-ready 8-page editorial PDF (`example/assets/sample_magazine.pdf`) with real searchable text, Table of Contents bookmarks, an internal page jump link, and an external link is bundled inside `example/`.

```bash
cd example
flutter run
```

---

## Testing Without Native PDFium

Inject a custom `PdfDocumentAdapter` via `PaperPdfSource.custom(...)` to write fast, deterministic unit and widget tests — see `test/helpers/fake_pdf_adapter.dart` in the repository.

---

## Troubleshooting

- **Web CORS errors:** Ensure the remote server sends `Access-Control-Allow-Origin` headers, or configure `corsProxyUrl` / `urlTransformer` on `PaperPdfSource.network`. See [doc/web_cors_and_wasm.md](https://github.com/govindtank/paper_pdf/blob/main/doc/web_cors_and_wasm.md).
- **iOS / macOS build errors:** Confirm deployment targets are set to **iOS 15.0+** and **macOS 12.0+** in your app's `Podfile` / Xcode settings (required by `pdfrx` / PDFium).
- **Password-protected PDFs:** `PaperPdfViewer` automatically shows a password prompt and supports retries. Override it with `passwordBuilder` for custom styling.

## ☕ Support & Donations

If `paper_pdf` saves you time or powers your application, consider supporting ongoing development:

* **Buy Me A Coffee:** [buymeacoffee.com/govindtanko](https://buymeacoffee.com/govindtanko)
* **GitHub Sponsors:** [github.com/sponsors/govindtank](https://github.com/govindtank)

---

## License

MIT License — see [LICENSE](https://github.com/govindtank/paper_pdf/blob/main/LICENSE).
