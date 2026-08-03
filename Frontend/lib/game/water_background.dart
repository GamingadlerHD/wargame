import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Covers the entire world (360 × 180 game units) with ocean blue
class WaterBackground extends Component {
  static final Paint _paint = Paint()..color = const Color(0xFF2E7BD6);

  @override
  void render(Canvas canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, 360, 180), _paint);
  }
}
