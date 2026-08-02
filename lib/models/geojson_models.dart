import 'dart:ui';

import 'package:flame/components.dart';

/// A parsed polygon with its outer ring and optional holes
class GeoPolygon {
  final List<Vector2> outerRing;
  final List<List<Vector2>> holes;
  final Rect boundingBox;
  final Path path;

  GeoPolygon({required this.outerRing, required this.holes})
    : boundingBox = _computeBounds(outerRing),
      path = _buildPath(outerRing, holes);

  static Rect _computeBounds(List<Vector2> ring) {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in ring) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static Path _buildPath(List<Vector2> outerRing, List<List<Vector2>> holes) {
    final path = Path()..fillType = PathFillType.evenOdd;

    if (outerRing.isNotEmpty) {
      path.moveTo(outerRing.first.x, outerRing.first.y);
      for (int i = 1; i < outerRing.length; i++) {
        path.lineTo(outerRing[i].x, outerRing[i].y);
      }
      path.close();
    }

    for (final hole in holes) {
      if (hole.isEmpty) continue;

      path.moveTo(hole.first.x, hole.first.y);
      for (int i = 1; i < hole.length; i++) {
        path.lineTo(hole[i].x, hole[i].y);
      }
      path.close();
    }

    return path;
  }
}

/// Latitude / Longitude coordinate
class LatLng {
  final double lat;
  final double lng;
  const LatLng(this.lat, this.lng);

  @override
  String toString() => 'LatLng($lat, $lng)';
}

/// Bounding box defined by top-left and bottom-right corners
class LatLngBounds {
  final LatLng topLeft;
  final LatLng bottomRight;
  const LatLngBounds(this.topLeft, this.bottomRight);
}
