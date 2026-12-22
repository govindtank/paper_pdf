import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// Result of computing a physical paper-fold crease across a rectangular sheet.
class CurlGeometry {
  /// Creates a [CurlGeometry].
  const CurlGeometry({
    required this.sheetRect,
    required this.corner,
    required this.dragPoint,
    required this.creasePoint,
    required this.creaseNormal,
    required this.remainingPolygon,
    required this.revealedPolygon,
    required this.backPolygon,
    required this.creaseStart,
    required this.creaseEnd,
    required this.progress,
    required this.isFromRight,
  });

  /// Original flat rectangle of the turning leaf.
  final Rect sheetRect;

  /// Starting corner of the curl on [sheetRect].
  final Offset corner;

  /// Constrained position of the dragged corner after hinge clamping.
  final Offset dragPoint;

  /// Midpoint lying on the perpendicular bisector fold crease.
  final Offset creasePoint;

  /// Unit normal pointing from the flat remaining region toward the lifted
  /// corner (i.e. into the revealed area).
  final Offset creaseNormal;

  /// Flat portion of the turning leaf that has not yet lifted.
  final List<Offset> remainingPolygon;

  /// Region vacated by the lifted corner (shows the next page underneath).
  final List<Offset> revealedPolygon;

  /// Folded underside polygon (reflection of [revealedPolygon] across the
  /// crease line).
  final List<Offset> backPolygon;

  /// Start point of the fold crease segment clipped to [sheetRect].
  final Offset creaseStart;

  /// End point of the fold crease segment clipped to [sheetRect].
  final Offset creaseEnd;

  /// Approximate curl completion progress from `0.0` (flat) to `1.0` (turned).
  final double progress;

  /// Whether the sheet curls starting from its right edge.
  final bool isFromRight;

  /// Computes a physically clamped [CurlGeometry] for [sheetRect].
  ///
  /// [rawDrag] is the pointer/animated target for [corner]. [hingeX] is the
  /// vertical spine line (`sheetRect.left` when curling from right,
  /// `sheetRect.right` when curling from left).
  static CurlGeometry compute({
    required Rect sheetRect,
    required bool isFromRight,
    required bool isFromBottom,
    required Offset rawDrag,
    double? hingeX,
  }) {
    final w = math.max(sheetRect.width, 1.0);
    final h = math.max(sheetRect.height, 1.0);

    final cornerX = isFromRight ? sheetRect.right : sheetRect.left;
    final cornerY = isFromBottom ? sheetRect.bottom : sheetRect.top;
    final corner = Offset(cornerX, cornerY);

    // No meaningful drag: sheet stays flat, zero progress, intact sheet.
    if ((rawDrag - corner).distance < 0.5) {
      return CurlGeometry(
        sheetRect: sheetRect,
        corner: corner,
        dragPoint: corner,
        creasePoint: corner,
        creaseNormal: Offset(isFromRight ? 1 : -1, 0),
        remainingPolygon: _rectCorners(sheetRect),
        revealedPolygon: const [],
        backPolygon: const [],
        creaseStart: corner,
        creaseEnd: corner,
        progress: 0.0,
        isFromRight: isFromRight,
      );
    }

    final effectiveHingeX =
        hingeX ?? (isFromRight ? sheetRect.left : sheetRect.right);
    final topHinge = Offset(effectiveHingeX, sheetRect.top);
    final bottomHinge = Offset(effectiveHingeX, sheetRect.bottom);
    final anchorHinge = isFromBottom ? bottomHinge : topHinge;
    final oppositeHinge = isFromBottom ? topHinge : bottomHinge;

    // Clamp drag point so paper never stretches beyond the hinge width or
    // diagonal length.
    var drag = rawDrag;
    final dxRaw = drag.dx - corner.dx;
    if (isFromRight && dxRaw > -0.5) {
      drag = Offset(corner.dx - 0.5, corner.dy);
    } else if (!isFromRight && dxRaw < 0.5) {
      drag = Offset(corner.dx + 0.5, corner.dy);
    }

    // Constrain to anchor hinge radius (sheet width).
    drag = _clampDistance(drag, anchorHinge, w);
    // Constrain to opposite hinge radius (sheet diagonal).
    final diag = math.sqrt(w * w + h * h);
    drag = _clampDistance(drag, oppositeHinge, diag * 0.995);

    // Clamp horizontal travel to a maximum of 2*w past the corner (full turn).
    final minX = isFromRight ? corner.dx - 2 * w : corner.dx;
    final maxX = isFromRight ? corner.dx : corner.dx + 2 * w;
    drag = Offset(drag.dx.clamp(minX, maxX), drag.dy);

    final delta = drag - corner;
    final dist = delta.distance;
    if (dist < 0.5) {
      return CurlGeometry(
        sheetRect: sheetRect,
        corner: corner,
        dragPoint: corner,
        creasePoint: corner,
        creaseNormal: Offset(isFromRight ? 1 : -1, 0),
        remainingPolygon: _rectCorners(sheetRect),
        revealedPolygon: const [],
        backPolygon: const [],
        creaseStart: corner,
        creaseEnd: corner,
        progress: 0.0,
        isFromRight: isFromRight,
      );
    }

    // Perpendicular bisector crease line between corner and drag.
    final creasePoint = Offset(
      (corner.dx + drag.dx) * 0.5,
      (corner.dy + drag.dy) * 0.5,
    );
    // Normal points from flat side toward the lifted corner.
    final normal = Offset(-delta.dx / dist, -delta.dy / dist);

    final rectPoly = _rectCorners(sheetRect);
    final remaining = _clipHalfPlane(
      rectPoly,
      creasePoint,
      normal,
      keepNegative: true,
    );
    final revealed = _clipHalfPlane(
      rectPoly,
      creasePoint,
      normal,
      keepNegative: false,
    );

    // Reflect revealed vertices across crease line to form the curled underside.
    final back = revealed
        .map((p) => reflectPointAcrossLine(p, creasePoint, normal))
        .toList(growable: false);

    // Find the two extreme points along the crease tangent inside the clipped
    // polygon to draw crease gradients cleanly.
    final tangent = Offset(-normal.dy, normal.dx);
    var minProj = double.infinity;
    var maxProj = -double.infinity;
    Offset creaseStart = creasePoint;
    Offset creaseEnd = creasePoint;
    for (final p in remaining) {
      final signed =
          (p.dx - creasePoint.dx) * normal.dx +
          (p.dy - creasePoint.dy) * normal.dy;
      if (signed.abs() <= 1.5) {
        final proj =
            (p.dx - creasePoint.dx) * tangent.dx +
            (p.dy - creasePoint.dy) * tangent.dy;
        if (proj < minProj) {
          minProj = proj;
          creaseStart = p;
        }
        if (proj > maxProj) {
          maxProj = proj;
          creaseEnd = p;
        }
      }
    }

    final travel = ((corner.dx - drag.dx) * (isFromRight ? 1 : -1)) / (2 * w);
    final progress = travel.clamp(0.0, 1.0);

    return CurlGeometry(
      sheetRect: sheetRect,
      corner: corner,
      dragPoint: drag,
      creasePoint: creasePoint,
      creaseNormal: normal,
      remainingPolygon: remaining,
      revealedPolygon: revealed,
      backPolygon: back,
      creaseStart: creaseStart,
      creaseEnd: creaseEnd,
      progress: progress,
      isFromRight: isFromRight,
    );
  }

  /// Convenience helper converting normalized turn progress `0.0..1.0` into a
  /// natural arc drag target (used for programmatic turns & snap animations).
  static Offset progressToDragPoint({
    required Rect sheetRect,
    required double progress,
    required bool isFromRight,
    required bool isFromBottom,
    double liftFactor = 0.22,
  }) {
    final t = progress.clamp(0.0, 1.0);
    final cornerX = isFromRight ? sheetRect.right : sheetRect.left;
    final cornerY = isFromBottom ? sheetRect.bottom : sheetRect.top;
    final x = isFromRight
        ? cornerX - t * sheetRect.width * 2.0
        : cornerX + t * sheetRect.width * 2.0;
    final lift = math.sin(t * math.pi) * sheetRect.height * liftFactor;
    final y = isFromBottom ? cornerY - lift : cornerY + lift;
    return Offset(x, y);
  }

  /// Computes the 2D reflection matrix across the fold crease line so an image
  /// can be drawn seamlessly onto the curled underside of the sheet.
  Matrix4 reflectionMatrix() {
    final nx = creaseNormal.dx;
    final ny = creaseNormal.dy;
    final px = creasePoint.dx;
    final py = creasePoint.dy;

    // Householder reflection: I - 2 n n^T
    final m00 = 1 - 2 * nx * nx;
    final m01 = -2 * nx * ny;
    final m10 = -2 * nx * ny;
    final m11 = 1 - 2 * ny * ny;

    // Translate origin -> creasePoint -> reflect -> translate back.
    final tx = px - (m00 * px + m01 * py);
    final ty = py - (m10 * px + m11 * py);

    return Matrix4(m00, m10, 0, 0, m01, m11, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1);
  }

  /// Reflects [point] across the line passing through [linePoint] with unit
  /// [lineNormal].
  static Offset reflectPointAcrossLine(
    Offset point,
    Offset linePoint,
    Offset lineNormal,
  ) {
    final signed =
        (point.dx - linePoint.dx) * lineNormal.dx +
        (point.dy - linePoint.dy) * lineNormal.dy;
    return Offset(
      point.dx - 2 * signed * lineNormal.dx,
      point.dy - 2 * signed * lineNormal.dy,
    );
  }

  /// Converts a polygon vertex list into a closed [Path].
  static Path polygonToPath(List<Offset> points) {
    final path = Path();
    if (points.length < 3) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    path.close();
    return path;
  }

  static Offset _clampDistance(Offset point, Offset center, double maxRadius) {
    final diff = point - center;
    final d = diff.distance;
    if (d <= maxRadius || d == 0) return point;
    return center + diff * (maxRadius / d);
  }

  static List<Offset> _rectCorners(Rect r) => <Offset>[
    r.topLeft,
    r.topRight,
    r.bottomRight,
    r.bottomLeft,
  ];

  /// Sutherland–Hodgman clip against a single half-plane defined by
  /// `(p - point) · normal`.
  static List<Offset> _clipHalfPlane(
    List<Offset> polygon,
    Offset point,
    Offset normal, {
    required bool keepNegative,
  }) {
    if (polygon.isEmpty) return const [];
    final output = <Offset>[];
    final sign = keepNegative ? -1.0 : 1.0;

    double signedDist(Offset p) =>
        ((p.dx - point.dx) * normal.dx + (p.dy - point.dy) * normal.dy) * sign;

    var prev = polygon.last;
    var prevDist = signedDist(prev);

    for (final curr in polygon) {
      final currDist = signedDist(curr);
      final prevIn = prevDist >= 0;
      final currIn = currDist >= 0;

      if (currIn != prevIn) {
        final denom = prevDist - currDist;
        final t = denom.abs() < 1e-9 ? 0.0 : (prevDist / denom).clamp(0.0, 1.0);
        output.add(
          Offset(
            prev.dx + (curr.dx - prev.dx) * t,
            prev.dy + (curr.dy - prev.dy) * t,
          ),
        );
      }
      if (currIn) {
        output.add(curr);
      }
      prev = curr;
      prevDist = currDist;
    }

    return output;
  }
}
