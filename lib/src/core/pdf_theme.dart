import 'package:flutter/material.dart';

import 'pdf_types.dart';

/// Physics and visual realism settings for page-flip and curl transitions.
@immutable
class PaperFlipStyle {
  /// Creates a [PaperFlipStyle].
  const PaperFlipStyle({
    this.duration = const Duration(milliseconds: 520),
    this.snapCurve = Curves.easeOutCubic,
    this.completionThreshold = 0.34,
    this.flingVelocityThreshold = 520.0,
    this.shadowIntensity = 0.36,
    this.spineShadowWidth = 28.0,
    this.paperGlossOpacity = 0.22,
    this.showBacksideContent = true,
    this.backsideOpacity = 0.12,
    this.backsideTint = const Color(0xFFF6F3EC),
    this.showPageEdges = true,
    this.maxEdgeThickness = 14.0,
    this.edgeColor = const Color(0xFFE6DFD3),
    this.edgeLineColor = const Color(0x3375685A),
    this.pageCornerRadius = 2.0,
    this.hardCover = false,
    this.hardCoverColor = const Color(0xFF2E3A48),
    this.showCornerPeek = true,
    this.cornerPeekSize = 36.0,
    this.perspectiveDepth = 0.0014,
    this.gutterGap = 0.0,
  }) : assert(completionThreshold > 0 && completionThreshold < 1),
       assert(shadowIntensity >= 0 && shadowIntensity <= 1),
       assert(paperGlossOpacity >= 0 && paperGlossOpacity <= 1),
       assert(backsideOpacity >= 0 && backsideOpacity <= 1);

  /// Duration for programmatic or released page turns.
  final Duration duration;

  /// Curve applied when animating a turn to completion or snap-back.
  final Curve snapCurve;

  /// Fractional drag progress (`0..1`) required to commit a page turn on
  /// slow release.
  final double completionThreshold;

  /// Horizontal fling velocity (px/s) that commits a page turn regardless of
  /// drag distance.
  final double flingVelocityThreshold;

  /// Strength of cast curl/flip shadows (`0.0` to `1.0`).
  final double shadowIntensity;

  /// Width in logical pixels of the center spine shadow in double spreads.
  final double spineShadowWidth;

  /// Opacity of the cylindrical specular sheen along the fold ridge.
  final double paperGlossOpacity;

  /// Whether faint mirrored content bleeds through the back of a curled sheet.
  final bool showBacksideContent;

  /// Opacity of mirrored ink on the underside of a curled sheet.
  final double backsideOpacity;

  /// Base paper color of the curled underside.
  final Color backsideTint;

  /// Whether to render stacked paper edge thickness on left/right sides.
  final bool showPageEdges;

  /// Maximum width of the stacked paper edge illusion in logical pixels.
  final double maxEdgeThickness;

  /// Fill color of the stacked paper edges.
  final Color edgeColor;

  /// Subtle divider line color painted inside stacked paper edges.
  final Color edgeLineColor;

  /// Corner radius for outer page edges.
  final double pageCornerRadius;

  /// Enables a firmer cover board style on the first and last pages.
  final bool hardCover;

  /// Border/board tint used when [hardCover] is enabled.
  final Color hardCoverColor;

  /// Shows a subtle dog-ear corner peek on desktop/web hover or idle hint.
  final bool showCornerPeek;

  /// Maximum corner peek lift size in logical pixels.
  final double cornerPeekSize;

  /// Perspective factor (`Matrix4.setEntry(3, 2, -perspectiveDepth)`) used in
  /// [PaperPdfAnimationMode.bookFlip3D].
  final double perspectiveDepth;

  /// Extra visual separation between left and right pages in spread mode.
  final double gutterGap;

  /// Returns a copy of this style with overridden fields.
  PaperFlipStyle copyWith({
    Duration? duration,
    Curve? snapCurve,
    double? completionThreshold,
    double? flingVelocityThreshold,
    double? shadowIntensity,
    double? spineShadowWidth,
    double? paperGlossOpacity,
    bool? showBacksideContent,
    double? backsideOpacity,
    Color? backsideTint,
    bool? showPageEdges,
    double? maxEdgeThickness,
    Color? edgeColor,
    Color? edgeLineColor,
    double? pageCornerRadius,
    bool? hardCover,
    Color? hardCoverColor,
    bool? showCornerPeek,
    double? cornerPeekSize,
    double? perspectiveDepth,
    double? gutterGap,
  }) {
    return PaperFlipStyle(
      duration: duration ?? this.duration,
      snapCurve: snapCurve ?? this.snapCurve,
      completionThreshold: completionThreshold ?? this.completionThreshold,
      flingVelocityThreshold:
          flingVelocityThreshold ?? this.flingVelocityThreshold,
      shadowIntensity: shadowIntensity ?? this.shadowIntensity,
      spineShadowWidth: spineShadowWidth ?? this.spineShadowWidth,
      paperGlossOpacity: paperGlossOpacity ?? this.paperGlossOpacity,
      showBacksideContent: showBacksideContent ?? this.showBacksideContent,
      backsideOpacity: backsideOpacity ?? this.backsideOpacity,
      backsideTint: backsideTint ?? this.backsideTint,
      showPageEdges: showPageEdges ?? this.showPageEdges,
      maxEdgeThickness: maxEdgeThickness ?? this.maxEdgeThickness,
      edgeColor: edgeColor ?? this.edgeColor,
      edgeLineColor: edgeLineColor ?? this.edgeLineColor,
      pageCornerRadius: pageCornerRadius ?? this.pageCornerRadius,
      hardCover: hardCover ?? this.hardCover,
      hardCoverColor: hardCoverColor ?? this.hardCoverColor,
      showCornerPeek: showCornerPeek ?? this.showCornerPeek,
      cornerPeekSize: cornerPeekSize ?? this.cornerPeekSize,
      perspectiveDepth: perspectiveDepth ?? this.perspectiveDepth,
      gutterGap: gutterGap ?? this.gutterGap,
    );
  }
}

/// Visual theme for `PaperPdfViewer` surfaces, paper styling, and overlays.
@immutable
class PaperPdfTheme {
  /// Creates a [PaperPdfTheme].
  const PaperPdfTheme({
    this.backgroundColor = const Color(0xFFECE9E2),
    this.backgroundGradient,
    this.pagePaperColor = Colors.white,
    this.pageShadowColor = const Color(0x3D000000),
    this.pageElevation = 14.0,
    this.pagePadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    this.toolbarColor,
    this.toolbarForegroundColor,
    this.accentColor,
    this.searchMatchColor = const Color(0x66FFD54F),
    this.activeSearchMatchColor = const Color(0xAAFF9800),
    this.linkHighlightColor = const Color(0x221E88E5),
    this.flipStyle = const PaperFlipStyle(),
    this.colorFilterPreset = PaperPdfColorFilterPreset.normal,
    this.customColorFilter,
  });

  /// Dark studio preset suited for night reading or glossy flipbooks.
  factory PaperPdfTheme.dark({
    PaperPdfColorFilterPreset colorFilterPreset =
        PaperPdfColorFilterPreset.darkInvert,
  }) {
    return PaperPdfTheme(
      backgroundColor: const Color(0xFF15181C),
      backgroundGradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1B2028), Color(0xFF101317)],
      ),
      pageShadowColor: const Color(0x80000000),
      toolbarColor: const Color(0xE61F242C),
      toolbarForegroundColor: const Color(0xFFF2F4F8),
      accentColor: const Color(0xFF7CB7FF),
      colorFilterPreset: colorFilterPreset,
      flipStyle: const PaperFlipStyle(
        edgeColor: Color(0xFF2D3138),
        edgeLineColor: Color(0x55111418),
        backsideTint: Color(0xFF22262D),
        shadowIntensity: 0.48,
      ),
    );
  }

  /// Warm editorial sepia preset.
  factory PaperPdfTheme.sepia() {
    return const PaperPdfTheme(
      backgroundColor: Color(0xFFE3D7C3),
      backgroundGradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFEADFCC), Color(0xFFD8C9B0)],
      ),
      pagePaperColor: Color(0xFFFAF3E3),
      accentColor: Color(0xFF8B5E34),
      colorFilterPreset: PaperPdfColorFilterPreset.sepia,
      flipStyle: PaperFlipStyle(
        edgeColor: Color(0xFFD4C4A8),
        backsideTint: Color(0xFFF2E7D2),
      ),
    );
  }

  /// Solid background color behind the document.
  final Color backgroundColor;

  /// Optional gradient painted behind the document instead of solid color.
  final Gradient? backgroundGradient;

  /// Base paper fill painted behind transparent PDF content.
  final Color pagePaperColor;

  /// Ambient shadow color beneath the book or single sheet.
  final Color pageShadowColor;

  /// Blur elevation for the resting sheet/book shadow.
  final double pageElevation;

  /// Viewport padding around the page or spread.
  final EdgeInsets pagePadding;

  /// Background tint for built-in HUD toolbars.
  final Color? toolbarColor;

  /// Icon/text color for built-in HUD toolbars.
  final Color? toolbarForegroundColor;

  /// Accent color for slider thumbs, active icons, and indicators.
  final Color? accentColor;

  /// Highlight color for inactive search matches.
  final Color searchMatchColor;

  /// Highlight color for the currently focused search match.
  final Color activeSearchMatchColor;

  /// Subtle hover/tap highlight tint for clickable PDF links.
  final Color linkHighlightColor;

  /// Physics and visual aesthetics for page turns.
  final PaperFlipStyle flipStyle;

  /// Active built-in reading color filter preset.
  final PaperPdfColorFilterPreset colorFilterPreset;

  /// Optional arbitrary [ColorFilter] overriding [colorFilterPreset].
  final ColorFilter? customColorFilter;

  /// Resolves the effective [ColorFilter], or `null` for original colors.
  ColorFilter? resolveColorFilter([PaperPdfColorFilterPreset? overridePreset]) {
    if (customColorFilter != null) return customColorFilter;
    return colorFilterForPreset(overridePreset ?? colorFilterPreset);
  }

  /// Returns a copy with overridden properties.
  PaperPdfTheme copyWith({
    Color? backgroundColor,
    Gradient? backgroundGradient,
    Color? pagePaperColor,
    Color? pageShadowColor,
    double? pageElevation,
    EdgeInsets? pagePadding,
    Color? toolbarColor,
    Color? toolbarForegroundColor,
    Color? accentColor,
    Color? searchMatchColor,
    Color? activeSearchMatchColor,
    Color? linkHighlightColor,
    PaperFlipStyle? flipStyle,
    PaperPdfColorFilterPreset? colorFilterPreset,
    ColorFilter? customColorFilter,
  }) {
    return PaperPdfTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
      pagePaperColor: pagePaperColor ?? this.pagePaperColor,
      pageShadowColor: pageShadowColor ?? this.pageShadowColor,
      pageElevation: pageElevation ?? this.pageElevation,
      pagePadding: pagePadding ?? this.pagePadding,
      toolbarColor: toolbarColor ?? this.toolbarColor,
      toolbarForegroundColor:
          toolbarForegroundColor ?? this.toolbarForegroundColor,
      accentColor: accentColor ?? this.accentColor,
      searchMatchColor: searchMatchColor ?? this.searchMatchColor,
      activeSearchMatchColor:
          activeSearchMatchColor ?? this.activeSearchMatchColor,
      linkHighlightColor: linkHighlightColor ?? this.linkHighlightColor,
      flipStyle: flipStyle ?? this.flipStyle,
      colorFilterPreset: colorFilterPreset ?? this.colorFilterPreset,
      customColorFilter: customColorFilter ?? this.customColorFilter,
    );
  }
}

/// Converts a [PaperPdfColorFilterPreset] into a Flutter [ColorFilter].
ColorFilter? colorFilterForPreset(PaperPdfColorFilterPreset preset) {
  switch (preset) {
    case PaperPdfColorFilterPreset.normal:
      return null;
    case PaperPdfColorFilterPreset.sepia:
      return const ColorFilter.matrix(<double>[
        0.92,
        0.08,
        0.04,
        0,
        8,
        0.05,
        0.86,
        0.04,
        0,
        3,
        0.03,
        0.08,
        0.70,
        0,
        -4,
        0,
        0,
        0,
        1,
        0,
      ]);
    case PaperPdfColorFilterPreset.warmNight:
      return const ColorFilter.matrix(<double>[
        0.96,
        0.04,
        0,
        0,
        0,
        0.02,
        0.86,
        0.02,
        0,
        0,
        0,
        0.04,
        0.68,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]);
    case PaperPdfColorFilterPreset.darkInvert:
      return const ColorFilter.matrix(<double>[
        -0.88,
        0,
        0,
        0,
        232,
        0,
        -0.88,
        0,
        0,
        232,
        0,
        0,
        -0.84,
        0,
        238,
        0,
        0,
        0,
        1,
        0,
      ]);
    case PaperPdfColorFilterPreset.grayscale:
      return const ColorFilter.matrix(<double>[
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]);
    case PaperPdfColorFilterPreset.highContrast:
      return const ColorFilter.matrix(<double>[
        1.35,
        0,
        0,
        0,
        -45,
        0,
        1.35,
        0,
        0,
        -45,
        0,
        0,
        1.35,
        0,
        -45,
        0,
        0,
        0,
        1,
        0,
      ]);
  }
}
