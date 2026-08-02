import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Subtle latitude / longitude grid for that "map" feel
class GridOverlay extends Component {
  static final Paint _paint = Paint()
    ..color = Colors.white.withOpacity(0.08)
    ..strokeWidth = 0.15;

  @override
  void render(Canvas canvas) {
    // Meridians every 30°
    for (int lng = 0; lng <= 360; lng += 30) {
      canvas.drawLine(
        Offset(lng.toDouble(), 0),
        Offset(lng.toDouble(), 180),
        _paint,
      );
    }
    // Parallels every 30°
    for (int lat = 0; lat <= 180; lat += 30) {
      canvas.drawLine(
        Offset(0, lat.toDouble()),
        Offset(360, lat.toDouble()),
        _paint,
      );
    }
  }
}
