import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/pdf_theme.dart';

/// Paints a smooth 3D perspective leaf flip around the center spine (or left
/// edge in single-page mode) with true front/back face swap at 90° and dynamic
/// ambient lighting.
class BookFlip3DPainter extends CustomPainter {
  /// Creates a [BookFlip3DPainter].
  BookFlip3DPainter({
    required this.progress,
    required this.style,
    required this.pagePaperColor,
    required this.bookRect,
    required this.turningFromRight,
    required this.isDoubleSpread,
    this.colorFilter,
    this.staticLeftRect,
    this.staticRightRect,
    this.staticLeftImage,
    this.staticRightImage,
    this.turningSheetRect,
    this.frontImage,
    this.backImage,
    this.revealedImage,
  });

  /// Turn progress from `0.0` (flat start) to `1.0` (completed turn).
  final double progress;

  /// Visual lighting & perspective style.
  final PaperFlipStyle style;

  /// Paper background fill.
  final Color pagePaperColor;

  /// Full visible book bounds.
  final Rect bookRect;

  /// Whether the leaf starts on the right side and swings to the left.
  final bool turningFromRight;

  /// Whether rendering an open 2-page spread.
  final bool isDoubleSpread;

  /// Optional theme color filter.
  final ColorFilter? colorFilter;

  /// Left stationary page rect.
  final Rect? staticLeftRect;

  /// Right stationary page rect.
  final Rect? staticRightRect;

  /// Stationary left image.
  final ui.Image? staticLeftImage;

  /// Stationary right image.
  final ui.Image? staticRightImage;

  /// Rect of the turning leaf before rotation.
  final Rect? turningSheetRect;

  /// Front face image of the leaf (`0.0..0.5`).
  final ui.Image? frontImage;

  /// Back face image of the leaf (`0.5..1.0`).
  final ui.Image? backImage;

  /// Image revealed underneath the lifting leaf.
  final ui.Image? revealedImage;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);
    final sheet = turningSheetRect ?? bookRect;

    // 1. Stationary base spread.
    if (isDoubleSpread) {
      if (staticLeftRect != null) {
        _drawPage(canvas, staticLeftRect!, staticLeftImage);
      }
      if (staticRightRect != null) {
        _drawPage(canvas, staticRightRect!, staticRightImage);
      }
    }

    // 2. Revealed page under the rotating leaf.
    _drawPage(canvas, sheet, revealedImage);

    // 3. Ambient shadow darkening the revealed side proportionally to the angle.
    if (style.shadowIntensity > 0) {
      final shadowAlpha = (math.sin(t * math.pi) * 0.42 * style.shadowIntensity)
          .clamp(0.0, 0.6);
      canvas.drawRect(
        sheet,
        Paint()..color = Colors.black.withValues(alpha: shadowAlpha),
      );
    }

    // 4. Spine shadow underneath the lifting leaf.
    if (isDoubleSpread) {
      _drawSpineShadow(canvas, bookRect);
    }

    // 5. Rotating 3D leaf around the hinge edge.
    final isFirstHalf = t < 0.5;
    final angle = turningFromRight ? t * math.pi : -t * math.pi;
    final hingeX = turningFromRight ? sheet.left : sheet.right;
    final pivotY = sheet.center.dy;

    final matrix = Matrix4.identity()
      ..translateByDouble(hingeX, pivotY, 0, 1)
      ..setEntry(3, 2, style.perspectiveDepth)
      ..rotateY(angle)
      ..translateByDouble(-hingeX, -pivotY, 0, 1);

    canvas.save();
    canvas.transform(matrix.storage);

    if (isFirstHalf) {
      _drawPage(canvas, sheet, frontImage);
      // Darken front as it turns away from the light source.
      final shade = (t * 2.0 * 0.34 * style.shadowIntensity).clamp(0.0, 0.5);
      canvas.drawRect(
        sheet,
        Paint()..color = Colors.black.withValues(alpha: shade),
      );
    } else {
      // Flip back face horizontally so it reads forward after passing 90°.
      canvas.save();
      canvas.translate(sheet.center.dx, 0);
      canvas.scale(-1, 1);
      canvas.translate(-sheet.center.dx, 0);
      if (backImage != null) {
        _drawPage(canvas, sheet, backImage);
      } else {
        canvas.drawRect(sheet, Paint()..color = style.backsideTint);
      }
      canvas.restore();

      // Gradually brighten back face as it settles flat.
      final shade = (((1.0 - t) * 2.0) * 0.34 * style.shadowIntensity).clamp(
        0.0,
        0.5,
      );
      canvas.drawRect(
        sheet,
        Paint()..color = Colors.black.withValues(alpha: shade),
      );
    }

    // Crisp border / hardcover edge around the rotating leaf.
    if (style.hardCover) {
      canvas.drawRect(
        sheet,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = style.hardCoverColor.withValues(alpha: 0.7),
      );
    }

    canvas.restore();
  }

  void _drawPage(Canvas canvas, Rect rect, ui.Image? image) {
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
    if (colorFilter != null) paint.colorFilter = colorFilter;
    canvas.save();
    canvas.clipRRect(rrect);
    canvas.drawImageRect(image, src, rect, paint);
    canvas.restore();
  }

  void _drawSpineShadow(Canvas canvas, Rect rect) {
    if (style.shadowIntensity <= 0 || style.spineShadowWidth <= 0) return;
    final half = style.spineShadowWidth * 0.5;
    final spineRect = Rect.fromLTWH(
      rect.center.dx - half,
      rect.top,
      style.spineShadowWidth,
      rect.height,
    );
    final shader = ui.Gradient.linear(
      Offset(spineRect.left, 0),
      Offset(spineRect.right, 0),
      <Color>[
        Colors.transparent,
        Colors.black.withValues(alpha: 0.14 * style.shadowIntensity),
        Colors.black.withValues(alpha: 0.28 * style.shadowIntensity),
        Colors.black.withValues(alpha: 0.14 * style.shadowIntensity),
        Colors.transparent,
      ],
      const <double>[0.0, 0.32, 0.5, 0.68, 1.0],
    );
    canvas.drawRect(spineRect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant BookFlip3DPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.frontImage != frontImage ||
        oldDelegate.backImage != backImage ||
        oldDelegate.revealedImage != revealedImage ||
        oldDelegate.staticLeftImage != staticLeftImage ||
        oldDelegate.staticRightImage != staticRightImage ||
        oldDelegate.bookRect != bookRect ||
        oldDelegate.style != style ||
        oldDelegate.colorFilter != colorFilter;
  }
}
