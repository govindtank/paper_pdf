/// A production-grade Flutter PDF viewer package with interactive physics-based
/// page curl, 3D book flip, spread layouts, RTL reading direction, full-text
/// search, bookmarks, outline drawer, and ref-counted memory safety.
library;

export 'src/controller/bookmark_store.dart';
export 'src/controller/paper_pdf_controller.dart' hide PaperPdfControllerHost;
export 'src/controller/search_controller.dart';
export 'src/core/pdf_config.dart';
export 'src/core/pdf_exceptions.dart';
export 'src/core/pdf_source.dart';
export 'src/core/pdf_theme.dart';
export 'src/core/pdf_types.dart';
export 'src/engine/pdf_document_adapter.dart';
export 'src/engine/pdf_page_cache.dart'
    show CachedPageImage, PdfCacheKey, PdfPageCache, PdfRenderTier;
export 'src/engine/pdf_page_models.dart';
export 'src/engine/render_scheduler.dart'
    show PdfRenderPriority, PdfRenderScheduler;
export 'src/layout/spread_calculator.dart';
export 'src/transitions/curl_geometry.dart';
export 'src/widgets/built_in_ui/default_toolbar.dart';
export 'src/widgets/built_in_ui/outline_drawer.dart';
export 'src/widgets/built_in_ui/search_bar_overlay.dart';
export 'src/widgets/built_in_ui/settings_sheet.dart';
export 'src/widgets/built_in_ui/state_views.dart';
export 'src/widgets/built_in_ui/thumbnail_strip.dart';
export 'src/widgets/paper_pdf_viewer.dart';
