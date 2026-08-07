import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../models/territory.dart';

/// Renders all land polygons with culling against the camera viewport
class GeoJsonLayer extends Component {
  final List<TerritoryUI> territories;
  final CameraComponent camera;

  GeoJsonLayer(this.territories, this.camera);

  static final Paint _landPaint = Paint()
    ..color = const Color(0xFF5D8C48)
    ..style = PaintingStyle.fill;
  @override
  void render(Canvas canvas) {
    final clipBounds = canvas.getLocalClipBounds();

    for (final territory in territories) {
      if (!territory.boundingBox.overlaps(clipBounds)) {
        continue;
      }

      final landPaint = Paint()
        ..color = territory.color
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = const Color.fromARGB(255, 0, 0, 0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.08 / camera.viewfinder.zoom;

      canvas.drawPath(territory.path, landPaint);
      canvas.drawPath(territory.path, borderPaint);
    }
  }
}
