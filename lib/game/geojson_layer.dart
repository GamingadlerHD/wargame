import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/geojson_models.dart';

/// Renders all land polygons with culling against the camera viewport
class GeoJsonLayer extends Component {
  final List<GeoPolygon> polygons;
  final CameraComponent camera;

  GeoJsonLayer(this.polygons, this.camera);

  static final Paint _landPaint = Paint()
    ..color = const Color(0xFF5D8C48)
    ..style = PaintingStyle.fill;

  @override
  void render(Canvas canvas) {
    final clipBounds = canvas.getLocalClipBounds();

    final borderPaint = Paint()
      ..color = const Color(0xFF3A5F2D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.08 / camera.viewfinder.zoom;

    for (final polygon in polygons) {
      if (!polygon.boundingBox.overlaps(clipBounds)) continue;

      canvas.drawPath(polygon.path, _landPaint);
      canvas.drawPath(polygon.path, borderPaint);
    }
  }
}
