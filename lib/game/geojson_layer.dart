import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/geojson_models.dart';

/// Renders all land polygons with culling against the camera viewport
class GeoJsonLayer extends Component {
  final List<GeoPolygon> polygons;

  GeoJsonLayer(this.polygons);

  static final Paint _landPaint = Paint()
    ..color = const Color(0xFF5D8C48)
    ..style = PaintingStyle.fill;

  static final Paint _borderPaint = Paint()
    ..color = const Color(0xFF3A5F2D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.08;

  @override
  void render(Canvas canvas) {
    // Simple culling: only draw if bounding box overlaps visible area
    final clipBounds = canvas.getLocalClipBounds();

    for (final polygon in polygons) {
      if (!polygon.boundingBox.overlaps(clipBounds)) continue;

      canvas.drawPath(polygon.path, _landPaint);
      canvas.drawPath(polygon.path, _borderPaint);
    }
  }
}
