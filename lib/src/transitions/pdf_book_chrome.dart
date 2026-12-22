import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/pdf_theme.dart';
import '../core/pdf_types.dart';

/// Paints ambient book shadows, stacked paper page edges proportional to
/// reading progress, optional hardcover boards, and a subtle idle/hover corner
/// peek affordance.
class PdfBookChromePainter extends CustomPainter {
  /// Creates a [PdfBookChromePainter].
  PdfBookChromePainter({
    required this.bookRect,
    required this.pageCount,
    required this.currentPage,
    required this.readingDirection,
    required this.isDoubleSpread,
    required this.theme,
    this.cornerPeekAmount = 0.0,
    this.peekOnRight = true,
  });

  /// Bounds of the resting sheet or open book spread.
  final Rect bookRect;

  /// Total number of pages in the document.
  final int pageCount;

  /// Current 1-based page number.
  final int currentPage;

  /// Active reading direction (mirrors edge stack weights for RTL).
  final PaperPdfReadingDirection readingDirection;

  /// Whether rendering a 2-page spread.
  final bool isDoubleSpread;

  /// Active visual theme.
  final PaperPdfTheme theme;

  /// Optional hover/idle dog-ear peek factor (`0.0..1.0`).
  final double cornerPeekAmount;

  /// Side where the corner peek renders.
  final bool peekOnRight;

  @override
  void paint(Canvas canvas, Size size) {
    if (bookRect.isEmpty) return;
    final style = theme.flipStyle;
    final progress = pageCount <= 1
        ? 0.0
        : ((currentPage - 1) / (pageCount - 1)).clamp(0.0, 1.0);

    final isRtl = readingDirection == PaperPdfReadingDirection.rtl;
    final leftFraction = isRtl ? (1.0 - progress) : progress;
    final rightFraction = isRtl ? progress : (1.0 - progress);

    final maxEdge = style.showPageEdges && pageCount > 1
        ? style.maxEdgeThickness * math.min(1.0, pageCount / 24.0)
        : 0.0;
    final leftEdgeW = (isDoubleSpread || leftFraction > 0)
        ? maxEdge * leftFraction
        : 0.0;
    final rightEdgeW = maxEdge * rightFraction;

    // 1. Optional hardcover backing board.
    if (style.hardCover) {
      final boardRect = Rect.fromLTRB(
        bookRect.left - leftEdgeW - 4,
        bookRect.top - 4,
        bookRect.right + rightEdgeW + 4,
        bookRect.bottom + 4,
      );
      final boardRRect = RRect.fromRectAndRadius(
        boardRect,
        Radius.circular(style.pageCornerRadius + 2),
      );
      canvas.drawRRect(
        boardRRect.shift(const Offset(0, 6)),
        Paint()
          ..color = theme.pageShadowColor
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, theme.pageElevation),
      );
      canvas.drawRRect(boardRRect, Paint()..color = style.hardCoverColor);
    } else {
      // Soft ambient drop shadow beneath the resting book.
      final shadowRect = Rect.fromLTRB(
        bookRect.left - leftEdgeW,
        bookRect.top + 4,
        bookRect.right + rightEdgeW,
        bookRect.bottom + 6,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          shadowRect,
          Radius.circular(style.pageCornerRadius),
        ),
        Paint()
          ..color = theme.pageShadowColor
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, theme.pageElevation),
      );
    }

    // 2. Stacked paper edge thickness illusions on left and right sides.
    if (leftEdgeW > 1.0) {
      _drawPageEdgeStack(
        canvas,
        Rect.fromLTRB(
          bookRect.left - leftEdgeW,
          bookRect.top + 1.5,
          bookRect.left,
          bookRect.bottom - 1.5,
        ),
        isLeft: true,
        style: style,
      );
    }
    if (rightEdgeW > 1.0) {
      _drawPageEdgeStack(
        canvas,
        Rect.fromLTRB(
          bookRect.right,
          bookRect.top + 1.5,
          bookRect.right + rightEdgeW,
          bookRect.bottom - 1.5,
        ),
        isLeft: false,
        style: style,
      );
    }

    // 3. Subtle desktop/web corner dog-ear peek cue on hover.
    if (cornerPeekAmount > 0.01 && style.showCornerPeek) {
      _drawCornerPeek(canvas, style);
    }
  }

  void _drawPageEdgeStack(
    Canvas canvas,
    Rect rect, {
    required bool isLeft,
    required PaperFlipStyle style,
  }) {
    canvas.drawRect(rect, Paint()..color = style.edgeColor);
    final linePaint = Paint()
      ..color = style.edgeLineColor
      ..strokeWidth = 0.7;
    const step = 2.6;
    if (isLeft) {
      for (var x = rect.right - step; x > rect.left + 0.5; x -= step) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), linePaint);
      }
    } else {
      for (var x = rect.left + step; x < rect.right - 0.5; x += step) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), linePaint);
      }
    }
  }

  void _drawCornerPeek(Canvas canvas, PaperFlipStyle style) {
    final s = style.cornerPeekSize * cornerPeekAmount.clamp(0.0, 1.0);
    if (s < 2) return;
    final path = Path();
    if (peekOnRight) {
      final br = bookRect.bottomRight;
      path
        ..moveTo(br.dx - s, br.dy)
        ..lineTo(br.dx, br.dy - s)
        ..lineTo(br.dx - s * 0.25, br.dy - s * 0.25)
        ..close();
    } else {
      final bl = bookRect.bottomLeft;
      path
        ..moveTo(bl.dx + s, bl.dy)
        ..lineTo(bl.dx, bl.dy - s)
        ..lineTo(bl.dx + s * 0.25, bl.dy - s * 0.25)
        ..close();
    }
    canvas.drawPath(
      path,
      Paint()..color = style.backsideTint.withValues(alpha: 0.92),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.16),
    );
  }

  @override
  bool shouldRepaint(covariant PdfBookChromePainter oldDelegate) {
    return oldDelegate.bookRect != bookRect ||
        oldDelegate.pageCount != pageCount ||
        oldDelegate.currentPage != currentPage ||
        oldDelegate.readingDirection != readingDirection ||
        oldDelegate.isDoubleSpread != isDoubleSpread ||
        oldDelegate.cornerPeekAmount != cornerPeekAmount ||
        oldDelegate.peekOnRight != peekOnRight ||
        oldDelegate.theme != theme;
  }
}
