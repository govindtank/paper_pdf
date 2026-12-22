<div align="center">

# 📄 paper_pdf

**A modern, physics-driven Flutter PDF viewer with realistic page curl, 3D book flip, adaptive spreads, RTL support, and zero-crash memory safety.**

[![pub package](https://img.shields.io/pub/v/paper_pdf.svg?color=4C6EF5&style=flat-square)](https://pub.dev/packages/paper_pdf)
[![pub points](https://img.shields.io/pub/points/paper_pdf?style=flat-square&color=00B0FF)](https://pub.dev/packages/paper_pdf/score)
[![Live Demo](https://img.shields.io/badge/Live%20Demo-Try%20on%20Web-00B4D8?style=flat-square&logo=googlechrome&logoColor=white)](https://govindtank.github.io/paper_pdf/)
[![License: MIT](https://img.shields.io/badge/License-MIT-2EC4B6.svg?style=flat-square)](https://github.com/govindtank/paper_pdf/blob/main/LICENSE)
[![Platforms](https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux%20%7C%20Web-5C6BC0?style=flat-square)](https://pub.dev/packages/paper_pdf)
[![Buy Me A Coffee](https://img.shields.io/badge/Donate-Buy%20Me%20A%20Coffee-FFDD00?style=flat-square&logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/govindtanko)
[![GitHub Sponsors](https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?style=flat-square&logo=githubsponsors&logoColor=white)](https://github.com/sponsors/govindtank)

[**🚀 Live Demo**](https://govindtank.github.io/paper_pdf/) · [**✨ Features**](#-highlights) · [**📦 Quick Start**](#-quick-start) · [**🎨 Customization**](#-customization) · [**🌐 Web & CORS**](https://github.com/govindtank/paper_pdf/blob/main/doc/web_cors_and_wasm.md)

</div>

---

## 🎬 Live Preview

> Try it directly in your browser: **[govindtank.github.io/paper_pdf](https://govindtank.github.io/paper_pdf/)** *(interactive Flutter Web build with bundled multi-page magazine PDF)*.

<div align="center">
  <table>
    <tr>
      <th align="center">Interactive Page Curl</th>
      <th align="center">Mid-Fold Shading & Sheen</th>
      <th align="center">Live Reading Studio</th>
      <th align="center">Page View & Thumbnails</th>
    </tr>
    <tr>
      <td align="center">
        <img src="https://raw.githubusercontent.com/govindtank/paper_pdf/main/doc/screenshots/demo.gif" width="200" alt="Interactive page curl demo animation" />
      </td>
      <td align="center">
        <img src="https://raw.githubusercontent.com/govindtank/paper_pdf/main/doc/screenshots/page_curl_mid.png" width="200" alt="Mid-curl fold geometry and specular paper sheen" />
      </td>
      <td align="center">
        <img src="https://raw.githubusercontent.com/govindtank/paper_pdf/main/doc/screenshots/settings_sheet.png" width="200" alt="Live Reading Experience settings sheet" />
      </td>
      <td align="center">
        <img src="https://raw.githubusercontent.com/govindtank/paper_pdf/main/doc/screenshots/dark_thumbnails.png" width="200" alt="Clean page view with lazy filmstrip thumbnail scrubber" />
      </td>
    </tr>
  </table>
  <sub>Captured on a physical Pixel 2 XL (Android 11) running the included <code>example/</code> showcase app.</sub>
</div>

---

## ✨ Highlights

Built on [`pdfrx`](https://pub.dev/packages/pdfrx) (**PDFium**) behind an abstract `PdfDocumentAdapter`, `paper_pdf` combines smooth book-grade animations with production engineering that fixes the common pitfalls of existing flipbook packages:

| Capability | What makes `paper_pdf` different |
| :--- | :--- |
| **Physics Page Curl & 3D Flip** | Real-time bisector fold geometry painted directly on `Canvas`/`ui.Image` — never fragile widget snapshots — with dynamic crease shadows, specular sheen, and **true opposite-page mapping** on double-spread turns. |
| **Zero-Crash Memory Safety** | Byte-budgeted, **reference-counted LRU bitmap cache** (`PdfPageCache`) defers `ui.Image.dispose()` until active animations finish painting, eliminating mid-flip disposed-image crashes on large PDFs. |
| **Progressive Rendering** | Dual-tier pipeline renders instant low-res thumbnails while flinging and cross-fades to crisp DPR-aware pages, canceling stale off-screen jobs automatically. |
| **Headless or Plug-and-Play** | Ship fast with the polished Material 3 HUD (toolbar, thumbnail scrubber, TOC drawer, search bar, settings sheet) **or** pass `showDefaultControls: false` and plug in your own UI. |
| **Adaptive & Global-Ready** | Single, Double Spread, and responsive Auto layouts with `coverPageSingle`, mixed aspect ratios, and full **LTR / RTL** mirroring (Arabic, Hebrew, Persian, manga). |
| **Zero Dependency Bloat** | Only `flutter`, `meta`, and `pdfrx`. Link opening, sound effects, and bookmark persistence use clean callbacks/adapters. |

---

## 🎞️ Transition Modes

| Mode | Visual Feel | Best For |
| :--- | :--- | :--- |
| `pageCurl` *(default)* | Interactive corner/edge cylinder curl with shadows, paper gloss & spring settle | Books, magazines, catalogs |
| `bookFlip3D` | 3D perspective leaf rotation around the spine with front/back face swap | Lookbooks, portfolios |
| `slide` | Smooth horizontal or vertical carousel with momentum snapping | Presentations, reports |
| `fade` | Editorial cross-fade dissolve with subtle scale settle | Minimal readers |
| `continuousScroll` | Classic seamless scroll view supporting mixed page sizes | Technical manuals, contracts |
| `none` | Instant switch (auto-used when system reduced-motion is enabled) | Accessibility & speed |
| *Custom* | `transitionBuilder` driven by normalized turn progress `0.0 → 1.0` | Branded transitions |

---

## 📦 Installation

```yaml
dependencies:
  paper_pdf: ^1.0.1
```

```bash
flutter pub get
```

### Platform Requirements

| Platform | Minimum Version | Notes |
| :--- | :--- | :--- |
| **Flutter / Dart** | Flutter `>=3.35.1` · Dart `>=3.9.0 <4.0.0` | Pure Dart/Flutter UI layer |
| **Android** | API 21+ | Standard Flutter setup |
| **iOS** | iOS 15+ | Required by `pdfrx` / PDFium |
| **macOS** | macOS 12+ | Required by `pdfrx` / PDFium |
| **Windows / Linux** | Windows 10+ / Modern Linux | Desktop x64 & arm64 |
| **Web** | Modern browsers (WASM) | See [Web WASM & CORS Guide](https://github.com/govindtank/paper_pdf/blob/main/doc/web_cors_and_wasm.md) |

---

## 🚀 Quick Start 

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
        toolbarConfig: const PaperPdfToolbarConfig(title: 'My Magazine'),
        onExternalLinkTap: (uri) => debugPrint('Link tapped: $uri'),
      ),
    );
  }
}
```

### Supported Sources

```dart
// Remote URL (with optional headers & Web CORS proxy)
PaperPdfViewer.network(
  'https://example.com/catalog.pdf',
  headers: const {'Authorization': 'Bearer <token>'},
  corsProxyUrl: 'https://your-cors-proxy.example.com/?url={url}',
);

// Local file (Android, iOS, macOS, Windows, Linux)
PaperPdfViewer(source: PaperPdfSource.file('/path/to/book.pdf'));

// In-memory bytes (all platforms including Web)
PaperPdfViewer(source: PaperPdfSource.bytes(bytes, cacheKey: 'doc-1'));
```

---

## 🎨 Customization

<details>
<summary><b>1. Imperative Controller (animations, spreads, RTL, filters, search, bookmarks)</b></summary>

```dart
final controller = PaperPdfController(
  initialAnimationMode: PaperPdfAnimationMode.pageCurl,
  initialLayoutMode: PaperPdfLayoutMode.auto,
  initialReadingDirection: PaperPdfReadingDirection.ltr,
  initialColorFilter: PaperPdfColorFilterPreset.sepia,
  initialCoverPageSingle: true,
);

// Live runtime switches
controller.setAnimationMode(PaperPdfAnimationMode.bookFlip3D);
controller.setLayoutMode(PaperPdfLayoutMode.doubleSpread);
controller.setReadingDirection(PaperPdfReadingDirection.rtl);
controller.setColorFilterPreset(PaperPdfColorFilterPreset.darkInvert);

// Navigation & zoom
controller.animateToPage(4);
controller.nextPage();
controller.setZoom(2.0);
controller.resetZoom();

// Full-text search
controller.searchController.search('chapter');
controller.searchController.nextMatch();

// Reactive bookmarks with JSON persistence hook
final bookmarks = PaperBookmarkStore(
  onChanged: (items) {
    final json = items.map((b) => b.toJson()).toList();
    // Persist json with SharedPreferences / Hive / backend
  },
);
```

</details>

<details>
<summary><b>2. Paper Physics, Hardcover & Dark Studio Theme</b></summary>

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
  onCornerGrab: () => playPaperRustleSound(),
  onFlipComplete: (page) => analytics.logPageView(page),
);
```

</details>

<details>
<summary><b>3. Headless Mode (Bring Your Own UI & Watermarks)</b></summary>

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/book.pdf'),
  controller: controller,
  showDefaultControls: false,
  toolbarBuilder: (context, ctrl) => ListenableBuilder(
    listenable: ctrl,
    builder: (_, _) => SafeArea(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(onPressed: ctrl.previousPage, icon: const Icon(Icons.arrow_back)),
          Text('${ctrl.currentPage} / ${ctrl.pageCount}'),
          IconButton(onPressed: ctrl.nextPage, icon: const Icon(Icons.arrow_forward)),
        ],
      ),
    ),
  ),
  pageOverlayBuilder: (context, pageNumber, _) => IgnorePointer(
    child: Center(
      child: Opacity(
        opacity: 0.08,
        child: Text('CONFIDENTIAL • p.$pageNumber'),
      ),
    ),
  ),
);
```

</details>

<details>
<summary><b>4. Custom Page Transition Builder</b></summary>

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/book.pdf'),
  transitionBuilder: (context, t) => Stack(
    children: [
      t.currentSpreadWidget,
      Transform.scale(
        scale: 0.85 + 0.15 * t.progress,
        child: Opacity(opacity: t.progress, child: t.targetSpreadWidget),
      ),
    ],
  ),
);
```

</details>

<details>
<summary><b>5. Memory & Render Cache Tuning</b></summary>

```dart
PaperPdfViewer(
  source: const PaperPdfSource.asset('assets/large_manual.pdf'),
  cacheConfig: const PaperPdfCacheConfig(
    maxMemoryBytes: 64 * 1024 * 1024, // 64 MB RAM budget
    thumbnailWidth: 220,
    maxRenderWidth: 2048,
    maxConcurrentRenders: 2,
    preloadRadius: 2,
  ),
);
```

</details>

---

## ⌨️ Keyboard, Mouse & Accessibility

- **Keyboard shortcuts (RTL-aware):** `ArrowLeft` / `ArrowRight`, `PageUp` / `PageDown`, `Space`, `Home` / `End`, `Ctrl/Cmd + +/-/0` zoom, `Ctrl/Cmd + F` search, `Esc` dismiss.
- **Mouse / trackpad:** Wheel page turning, `Ctrl/Cmd + scroll` zoom, hover corner dog-ear peek cue.
- **Accessibility:** Semantic labels, screen-reader page announcements, and automatic reduced-motion fallback.

---

## 🧪 Running the Example & Tests

An offline-ready 8-page editorial PDF (`example/assets/sample_magazine.pdf`) with searchable text, Table of Contents bookmarks, an internal page link, and an external link is bundled in `example/`.

```bash
cd example
flutter run
```

To run the package's unit and widget tests (no native PDFium required thanks to `FakePdfDocumentAdapter`):

```bash
flutter test
```

---

## ☕ Support & Sponsor

If `paper_pdf` saves you time or powers your app, consider supporting ongoing development:

<div align="center">
  <a href="https://buymeacoffee.com/govindtanko">
    <img src="https://img.shields.io/badge/Buy%20Me%20A%20Coffee-Support%20Development-FFDD00?style=for-the-badge&logo=buymeacoffee&logoColor=black" alt="Buy Me A Coffee" />
  </a>
  &nbsp;&nbsp;
  <a href="https://github.com/sponsors/govindtank">
    <img src="https://img.shields.io/badge/GitHub%20Sponsors-Become%20a%20Sponsor-ea4aaa?style=for-the-badge&logo=githubsponsors&logoColor=white" alt="GitHub Sponsors" />
  </a>
</div>

---

## 🤝 Contributing & License

Issues and pull requests are welcome on [GitHub](https://github.com/govindtank/paper_pdf).

Released under the [MIT License](https://github.com/govindtank/paper_pdf/blob/main/LICENSE) © 2026 Govind Tank.
