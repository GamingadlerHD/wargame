import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/geojson_models.dart';
import '../utils/coordinate_utils.dart';
import 'geojson_layer.dart';
import 'grid_overlay.dart';
import 'water_background.dart';
import '../models/territory.dart';
import 'map_tap_layer.dart';

class WorldMapGame extends FlameGame
    with PanDetector, ScrollDetector, ScaleDetector {
  final List<Territory> territories;
  final LatLng initialCenter;
  final LatLngBounds cameraBounds;
  final double minZoom;
  final double maxZoom;
  final bool infiniteDrag;

  late CameraComponent mapCamera;
  late World mapWorld;
  late Rect _boundsRect;
  late double _minAllowedZoom;

  double _baseZoom = 1.0;
  bool _scaleActive = false;
  Territory? _selectedTerritory;

  WorldMapGame({
    required this.territories,
    required this.initialCenter,
    required this.cameraBounds,
    this.minZoom = 0.8,
    this.maxZoom = 8000.0,
    this.infiniteDrag = false,
  });

  @override
  Future<void> onLoad() async {
    _boundsRect = CoordinateUtils.boundsToRect(cameraBounds);

    mapWorld = World();
    mapCamera = CameraComponent(world: mapWorld);

    await addAll([mapWorld, mapCamera]);

    // Layers: water → grid → land
    mapWorld.add(WaterBackground());
    mapWorld.add(GridOverlay());
    if (territories.isNotEmpty) {
      mapWorld.add(GeoJsonLayer(territories, mapCamera));
      mapWorld.add(
        MapTapLayer(
          territories: territories,
          onTerritorySelected: _selectTerritory,
        ),
      );
    }

    // Initial camera position
    final startPos = CoordinateUtils.latLngToGame(initialCenter);

    // Fit the camera to the smaller map dimension so zooming out does not
    // expose more than the configured view area.
    final boundsWidth = _boundsRect.width;
    final boundsHeight = _boundsRect.height;

    final zoomX = size.x / boundsWidth;
    final zoomY = size.y / boundsHeight;
    final fitZoom = math.max(zoomX, zoomY);
    final initialZoom = fitZoom.clamp(minZoom, maxZoom);
    _minAllowedZoom = initialZoom;

    mapCamera.viewfinder
      ..zoom = initialZoom
      ..anchor = Anchor.center
      ..position = Vector2(startPos.x, startPos.y);

    _baseZoom = initialZoom;
  }

  void _selectTerritory(Territory? territory) {
    _selectedTerritory = territory;

    if (territory == null) {
      debugPrint('Clicked water');
      return;
    }

    debugPrint(
      'Selected ${territory.name}: '
      '${territory.population} population, '
      '${territory.troops} troops',
    );

    // Examples:
    // territory.troops += 100;
    // territory.buildings.add(Building(type: 'Barracks'));
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      _clampCamera();
    }
  }

  // ─── Pan / Drag ─────────────────────────────────────────────
  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (_scaleActive) return;

    final delta = info.delta.global;
    final viewfinder = mapCamera.viewfinder;
    final zoom = viewfinder.zoom;

    // Invert delta because dragging moves the world opposite to the finger
    viewfinder.position -= delta / zoom;
    _clampCamera();
  }

  // ─── Mouse Wheel Zoom ───────────────────────────────────────
  @override
  void onScroll(PointerScrollInfo info) {
    final zoomDelta = -info.scrollDelta.global.y * 0.001;
    _applyZoom(zoomDelta, info.eventPosition.global);
  }

  // ─── Pinch Zoom (mobile) ────────────────────────────────────
  @override
  void onScaleStart(ScaleStartInfo info) {
    _scaleActive = true;
    _baseZoom = mapCamera.viewfinder.zoom;
  }

  @override
  void onScaleUpdate(ScaleUpdateInfo info) {
    // Handle both old and new Flame API versions
    double scaleFactor;
    try {
      // Flame 1.18+ : info.scale is a double
      scaleFactor = info.scale as double;
    } catch (e) {
      // Fallback: compute from delta if needed
      scaleFactor = 1.0;
    }

    final newZoom = (_baseZoom * scaleFactor).clamp(_minAllowedZoom, maxZoom);
    mapCamera.viewfinder.zoom = newZoom;

    // Pan during pinch
    final delta = info.delta.global;
    mapCamera.viewfinder.position -= delta / newZoom;
    _clampCamera();
  }

  @override
  void onScaleEnd(ScaleEndInfo info) {
    _scaleActive = false;
  }

  // ─── Helpers ────────────────────────────────────────────────
  void _applyZoom(double delta, Vector2 anchor) {
    final viewfinder = mapCamera.viewfinder;
    final oldZoom = viewfinder.zoom;
    final newZoom = (oldZoom * (1 + delta)).clamp(_minAllowedZoom, maxZoom);

    if (newZoom == oldZoom) return;

    // Zoom towards mouse pointer / pinch center
    final worldAnchor = mapCamera.globalToLocal(anchor);
    final zoomRatio = newZoom / oldZoom;

    viewfinder.zoom = newZoom;
    viewfinder.position =
        worldAnchor - (worldAnchor - viewfinder.position) / zoomRatio;

    _clampCamera();
  }

  void _clampCamera() {
    final viewfinder = mapCamera.viewfinder;
    final zoom = viewfinder.zoom;

    // Viewport size in world units
    final viewW = size.x / zoom;
    final viewH = size.y / zoom;

    final halfViewW = viewW / 2;
    final halfViewH = viewH / 2;

    // Clamp center so the camera never shows outside the bounds
    double cx = viewfinder.position.x;
    double cy = viewfinder.position.y;

    final minX = _boundsRect.left + halfViewW;
    final maxX = _boundsRect.right - halfViewW;
    final minY = _boundsRect.top + halfViewH;
    final maxY = _boundsRect.bottom - halfViewH;

    if (infiniteDrag) {
      cx = _wrapValue(cx, _boundsRect.left, _boundsRect.right);
    } else {
      if (minX <= maxX) {
        cx = cx.clamp(minX, maxX);
      } else {
        cx = _boundsRect.center.dx;
      }
    }

    if (minY <= maxY) {
      cy = cy.clamp(minY, maxY);
    } else {
      cy = _boundsRect.center.dy;
    }

    viewfinder.position = Vector2(cx, cy);
  }

  double _wrapValue(double value, double min, double max) {
    final range = max - min;
    if (range <= 0) return min;

    var wrapped = (value - min) % range;
    if (wrapped < 0) {
      wrapped += range;
    }

    return min + wrapped;
  }
}
