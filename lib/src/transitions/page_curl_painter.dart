import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/pdf_theme.dart';
import 'curl_geometry.dart';

/// Paints a realistic interactive cylinder page curl directly onto a [Canvas]
/// using cached [ui.Image] bitmaps (never fragile widget snapshots).
///
/// Handles both single-page sheets and double-page open book spreads, with
/// dynamic fold crease shadows, specular paper sheen, underside translucency
/// or true reverse-page content, and spine gutter depth.
class PageCurlPainter extends CustomPainter {
  /// Creates a [PageCurlPainter].
  PageCurlPainter({
    required this.geometry,
    required this.style,
    required this.pagePaperColor,
    this.colorFilter,
    this.isDoubleSpread = false,
    this.bookRect,
    this.staticLeftRect,
    this.staticRightRect,
    this.staticLeftImage,
    this.staticRightImage,
    this.turningFrontImage,
    this.revealedImage,
    this.turningBackImage,
    this.turningSheetFromRight = true,
  });

  /// Precomputed curl fold geometry for the active leaf.
  final CurlGeometry geometry;

  /// Visual physics/lighting customization.
  final PaperFlipStyle style;

  /// Base paper fill behind rendered PDF images.
  final Color pagePaperColor;

  /// Optional reading theme color filter (sepia, dark invert, etc.).
  final ColorFilter? colorFilter;

  /// Whether rendering an open 2-page spread.
  final bool isDoubleSpread;

  /// Total book bounds (for gutter shadow in double-spread mode).
  final Rect? bookRect;

  /// Opposite static page rect on the left (double-spread only).
  final Rect? staticLeftRect;

  /// Opposite static page rect on the right (double-spread only).
  final Rect? staticRightRect;

  /// Cached image for the stationary left page.
  final ui.Image? staticLeftImage;

  /// Cached image for the stationary right page.
  final ui.Image? staticRightImage;

  /// Front image of the actively turning leaf.
  final ui.Image? turningFrontImage;

  /// Image revealed underneath the lifted corner.
  final ui.Image? revealedImage;

  /// Optional image painted on the reverse/underside of the curled leaf
  /// (used for the real opposite page in double-spread turns).
  final ui.Image? turningBackImage;

  /// Whether the turning leaf hinges on its left edge (curling from right).
  final bool turningSheetFromRight;

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = geometry.sheetRect;
    final hasCurl =
        geometry.remainingPolygon.length >= 3 ||
        geometry.revealedPolygon.length >= 3;

    // 1. Draw stationary opposite side (double-spread mode).
    if (isDoubleSpread) {
      if (staticLeftRect != null && staticLeftImage != null) {
        _drawPageSurface(canvas, staticLeftRect!, staticLeftImage);
      } else if (staticLeftRect != null) {
        _drawBlankPaper(canvas, staticLeftRect!);
      }
      if (staticRightRect != null && staticRightImage != null) {
        _drawPageSurface(canvas, staticRightRect!, staticRightImage);
      } else if (staticRightRect != null) {
        _drawBlankPaper(canvas, staticRightRect!);
      }
    }

    if (!hasCurl || geometry.progress <= 0.001) {
      _drawPageSurface(canvas, sheet, turningFrontImage);
      if (isDoubleSpread && bookRect != null) {
        _drawSpineShadow(canvas, bookRect!);
      }
      return;
    }

    // 2. Draw the revealed page beneath the lifted corner.
    _drawPageSurface(canvas, sheet, revealedImage);

    // 3. Draw cast shadow from the curled flap onto the revealed page.
    if (geometry.revealedPolygon.length >= 3 && style.shadowIntensity > 0) {
      _drawRevealedShadow(canvas, sheet);
    }

    // 4. Draw the flat remaining portion of the turning leaf.
    if (geometry.remainingPolygon.length >= 3) {
      final remPath = CurlGeometry.polygonToPath(geometry.remainingPolygon);
      canvas.save();
      canvas.clipPath(remPath);
      _drawPageSurface(canvas, sheet, turningFrontImage);
      _drawCreaseRidgeShadow(canvas, sheet);
      canvas.restore();
    }

    // 5. Center spine shadow across the resting book.
    if (isDoubleSpread && bookRect != null) {
      _drawSpineShadow(canvas, bookRect!);
    }

    // 6. Draw the curled underside flap (with true reverse page or translucent
    // paper bleed).
    if (geometry.backPolygon.length >= 3) {
      final backPath = CurlGeometry.polygonToPath(geometry.backPolygon);

      // Soft drop shadow cast outward by the lifted flap edge.
      if (style.shadowIntensity > 0) {
        final shadowShift =
            geometry.creaseNormal *
            (10.0 * math.sin(geometry.progress * math.pi).clamp(0.15, 1.0));
        canvas.save();
        if (isDoubleSpread && bookRect != null) {
          canvas.clipRect(bookRect!.inflate(style.maxEdgeThickness + 24));
        }
        canvas.translate(-shadowShift.dx * 0.45, -shadowShift.dy * 0.45);
        canvas.drawPath(
          backPath,
          Paint()
            ..color = Colors.black.withValues(
              alpha: 0.24 * style.shadowIntensity,
            )
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        canvas.restore();
      }

      canvas.save();
      canvas.clipPath(backPath);

      // Fill base underside paper color.
      canvas.drawPath(backPath, Paint()..color = style.backsideTint);

      // Apply exact crease reflection matrix so content aligns seamlessly.
      final matrix = geometry.reflectionMatrix();
      canvas.transform(matrix.storage);

      if (turningBackImage != null) {
        // Real opposite page on the reverse side (double-spread book turn).
        _drawMirroredBackPage(canvas, sheet, turningBackImage!);
      } else if (style.showBacksideContent && turningFrontImage != null) {
        // Subtle reverse ink bleed on single-sheet vellum paper.
        final paint = Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(255, 255, 255, style.backsideOpacity);
        if (colorFilter != null) paint.colorFilter = colorFilter;
        canvas.drawImageRect(
          turningFrontImage!,
          Rect.fromLTWH(
            0,
            0,
            turningFrontImage!.width.toDouble(),
            turningFrontImage!.height.toDouble(),
          ),
          sheet,
          paint,
        );
      }

      canvas.restore();

      // Draw cylindrical paper sheen & curl fold edge shading on top.
      canvas.save();
      canvas.clipPath(backPath);
      _drawBacksideLighting(canvas);
      canvas.restore();

      // Crisp subtle hairline along the physical paper edge.
      canvas.drawPath(
        backPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = style.hardCover ? 1.6 : 0.7
          ..color = style.hardCover
              ? style.hardCoverColor.withValues(alpha: 0.7)
              : Colors.black.withValues(alpha: 0.14),
      );
    }
  }

  void _drawBlankPaper(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(style.pageCornerRadius),
    );
    canvas.drawRRect(rrect, Paint()..color = pagePaperColor);
  }

  void _drawPageSurface(Canvas canvas, Rect rect, ui.Image? image) {
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(style.pageCornerRadius),
    );
    canvas.drawRRect(rrect, Paint()..color = pagePaperColor);

    if (image == null) return;
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (colorFilter != null) {
      paint.colorFilter = colorFilter;
    }
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawImageRect(image, src, rect, paint);
    canvas.restore();
  }

  void _drawMirroredBackPage(Canvas canvas, Rect sheet, ui.Image backImage) {
    // Undo local horizontal mirror so the next spread's facing page reads
    // forward right-side up when folded open!
    final centerX = sheet.center.dx;
    canvas.save();
    canvas.translate(centerX, 0);
    canvas.scale(-1, 1);
    canvas.translate(-centerX, 0);
    _drawPageSurface(canvas, sheet, backImage);
    canvas.restore();
  }

  void _drawRevealedShadow(Canvas canvas, Rect sheet) {
    final revPath = CurlGeometry.polygonToPath(geometry.revealedPolygon);
    final span = math.max(sheet.width * 0.24, 32.0);
    final p0 = geometry.creasePoint;
    final p1 = p0 + geometry.creaseNormal * span;

    final shader = ui.Gradient.linear(
      p0,
      p1,
      <Color>[
        Colors.black.withValues(alpha: 0.44 * style.shadowIntensity),
        Colors.black.withValues(alpha: 0.14 * style.shadowIntensity),
        Colors.transparent,
      ],
      const <double>[0.0, 0.36, 1.0],
    );
    canvas.drawPath(revPath, Paint()..shader = shader);
  }

  void _drawCreaseRidgeShadow(Canvas canvas, Rect sheet) {
    if (style.shadowIntensity <= 0 && style.paperGlossOpacity <= 0) return;
    final span = math.max(sheet.width * 0.08, 16.0);
    final p0 = geometry.creasePoint;
    final p1 = p0 - geometry.creaseNormal * span;

    final shader = ui.Gradient.linear(
      p0,
      p1,
      <Color>[
        Colors.black.withValues(alpha: 0.16 * style.shadowIntensity),
        Colors.white.withValues(alpha: style.paperGlossOpacity * 0.35),
        Colors.transparent,
      ],
      const <double>[0.0, 0.45, 1.0],
    );
    canvas.drawRect(sheet, Paint()..shader = shader);
  }

  void _drawBacksideLighting(Canvas canvas) {
    // Cylindrical specular highlight near the fold line + gentle edge darkening.
    final span = math.max(geometry.sheetRect.width * 0.32, 42.0);
    final p0 = geometry.creasePoint;
    // In reflected space, the fold moves in the negative normal direction.
    final p1 = p0 - geometry.creaseNormal * span;

    final sheen = ui.Gradient.linear(
      p0,
      p1,
      <Color>[
        Colors.black.withValues(alpha: 0.18 * style.shadowIntensity),
        Colors.white.withValues(alpha: style.paperGlossOpacity),
        Colors.black.withValues(alpha: 0.04 * style.shadowIntensity),
        Colors.transparent,
      ],
      const <double>[0.0, 0.16, 0.55, 1.0],
    );
    canvas.drawPaint(Paint()..shader = sheen);
  }

  void _drawSpineShadow(Canvas canvas, Rect bookRect) {
    if (style.shadowIntensity <= 0 || style.spineShadowWidth <= 0) return;
    final centerX = bookRect.center.dx;
    final half = style.spineShadowWidth * 0.5;
    final rect = Rect.fromLTWH(
      centerX - half,
      bookRect.top,
      style.spineShadowWidth,
      bookRect.height,
    );
    final shader = ui.Gradient.linear(
      Offset(rect.left, 0),
      Offset(rect.right, 0),
      <Color>[
        Colors.transparent,
        Colors.black.withValues(alpha: 0.16 * style.shadowIntensity),
        Colors.black.withValues(alpha: 0.28 * style.shadowIntensity),
        Colors.black.withValues(alpha: 0.16 * style.shadowIntensity),
        Colors.transparent,
      ],
      const <double>[0.0, 0.32, 0.5, 0.68, 1.0],
    );
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant PageCurlPainter oldDelegate) {
    return oldDelegate.geometry.dragPoint != geometry.dragPoint ||
        oldDelegate.geometry.sheetRect != geometry.sheetRect ||
        oldDelegate.turningFrontImage != turningFrontImage ||
        oldDelegate.revealedImage != revealedImage ||
        oldDelegate.turningBackImage != turningBackImage ||
        oldDelegate.staticLeftImage != staticLeftImage ||
        oldDelegate.staticRightImage != staticRightImage ||
        oldDelegate.style != style ||
        oldDelegate.colorFilter != colorFilter ||
        oldDelegate.pagePaperColor != pagePaperColor;
  }
}
