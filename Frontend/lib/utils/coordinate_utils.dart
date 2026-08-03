import 'dart:ui';

import 'dart:math' as math;

import 'package:flame/components.dart';
import '../models/geojson_models.dart';

/// World coordinate system:
/// - Game X: longitude + 180  → range [0, 360]
/// - Game Y: 90 - latitude    → range [0, 180]
/// Top-left (0,0)     = (-180°,  90°) North Pole, International Date Line
/// Bottom-right (360,180) = ( 180°, -90°) South Pole, IDL
class CoordinateUtils {
  static Vector2 latLngToGame(LatLng coord) {
    return Vector2(coord.lng + 180.0, 90.0 - coord.lat);
  }

  static LatLng gameToLatLng(Vector2 pos) {
    return LatLng(90.0 - pos.y, pos.x - 180.0);
  }

  static Rect boundsToRect(LatLngBounds bounds) {
    final leftLng = math.min(bounds.topLeft.lng, bounds.bottomRight.lng);
    final rightLng = math.max(bounds.topLeft.lng, bounds.bottomRight.lng);
    final topLat = math.max(bounds.topLeft.lat, bounds.bottomRight.lat);
    final bottomLat = math.min(bounds.topLeft.lat, bounds.bottomRight.lat);

    final tl = latLngToGame(LatLng(topLat, leftLng));
    final br = latLngToGame(LatLng(bottomLat, rightLng));
    return Rect.fromLTRB(tl.x, tl.y, br.x, br.y);
  }
}
