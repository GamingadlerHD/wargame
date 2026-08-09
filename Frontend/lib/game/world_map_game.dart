import 'dart:async';
import 'dart:async' as async;
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:wargame/api/territory.api.dart';
import 'package:wargame/components/TerritoryInfoPopup.dart' hide Territory;
import 'package:wargame/utils/convertUtils.dart';
import '../api/game.api.dart' as game_api;
import '../api/territory.api.dart' as territory_api;
import '../models/geojson_models.dart';
import '../utils/coordinate_utils.dart';
import 'geojson_layer.dart';
import 'grid_overlay.dart';
import 'water_background.dart';
import '../models/territory.dart';
import 'map_tap_layer.dart';

class WorldMapGame extends FlameGame with ScrollDetector, ScaleDetector {
  final List<TerritoryUI> territories;
  final int gameId;
  final LatLng initialCenter;
  final LatLngBounds cameraBounds;
  final double minZoom;
  final double maxZoom;
  final bool infiniteDrag;
  final double? initialZoom;
  final List<game_api.Country> countries;

  late CameraComponent mapCamera;
  late World mapWorld;
  late Rect _boundsRect;
  late double _minAllowedZoom;
  late final Map<String, TerritoryUI> _territoriesById;

  double _baseZoom = 1.0;
  bool _scaleActive = false;
  bool _isRefreshingTerritories = false;
  TerritoryUI? _selectedTerritory;
  async.Timer? _territoryRefreshTimer;

  WorldMapGame({
    required this.territories,
    required this.gameId,
    required this.initialCenter,
    required this.cameraBounds,
    required this.countries,
    this.minZoom = 0.8,
    this.maxZoom = 8000.0,
    this.infiniteDrag = false,
    this.initialZoom,
  });

  @override
  Future<void> onLoad() async {
    _boundsRect = CoordinateUtils.boundsToRect(cameraBounds);

    mapWorld = World();
    mapCamera = CameraComponent(world: mapWorld);

    await addAll([mapWorld, mapCamera]);

    _territoriesById = {
      for (final territory in territories) territory.id: territory,
    };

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

    await _refreshTerritories();
    _territoryRefreshTimer = async.Timer.periodic(const Duration(seconds: 10), (
      _,
    ) {
      _refreshTerritories();
    });

    // Initial camera position
    final startPos = CoordinateUtils.latLngToGame(initialCenter);

    // Fit the camera to the smaller map dimension so zooming out does not
    // expose more than the configured view area.
    final boundsWidth = _boundsRect.width;
    final boundsHeight = _boundsRect.height;

    final zoomX = size.x / boundsWidth;
    final zoomY = size.y / boundsHeight;
    final fitZoom = math.max(zoomX, zoomY);
    final minFitZoom = fitZoom.clamp(minZoom, maxZoom);
    _minAllowedZoom = minFitZoom;

    final startZoom = (initialZoom ?? minFitZoom).clamp(
      _minAllowedZoom,
      maxZoom,
    );

    mapCamera.viewfinder
      ..zoom = startZoom
      ..anchor = Anchor.center
      ..position = Vector2(startPos.x, startPos.y);

    _baseZoom = startZoom;
  }

  Future<void> _refreshTerritories() async {
    if (_isRefreshingTerritories) {
      return;
    }

    _isRefreshingTerritories = true;

    try {
      final backendTerritories = await game_api.GameApi().getGameTerritories(
        gameId,
      );

      for (final backendTerritory in backendTerritories) {
        final territory = _territoriesById[backendTerritory.jsonPoligonId];
        if (territory == null) {
          continue;
        }

        final ownerCountry = backendTerritory.owner?.country;
        final resolvedCountry =
            ownerCountry == null || ownerCountry.trim().isEmpty
            ? territory.country
            : ownerCountry;

        final hexColor = countries
            .firstWhere((c) => c.name == resolvedCountry)
            .color;
        territory.color = hexToColor(hexColor);
        territory.ownerId = backendTerritory.ownerId?.toString();
      }
    } catch (error) {
      debugPrint('Failed to refresh territories: $error');
    } finally {
      _isRefreshingTerritories = false;
    }
  }

  @override
  void onRemove() {
    _territoryRefreshTimer?.cancel();
    _territoryRefreshTimer = null;
    super.onRemove();
  }

  Future<void> _selectTerritory(TerritoryUI? territory) async {
    _selectedTerritory = territory;

    if (territory == null) {
      debugPrint('Clicked water');
      return;
    }

    final context = buildContext;
    if (context == null) {
      debugPrint('No context available for showing territory info');
      return;
    }
    final TerritoryData td = await territory_api.TerritoryApi()
        .getTerritoryData(gameId, territory.poligonId);
    await TerritoryInfoSheet.show(context, territory, td, gameId: gameId);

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
      final zoomX = size.x / _boundsRect.width;
      final zoomY = size.y / _boundsRect.height;
      final fitZoom = math.max(zoomX, zoomY);
      _minAllowedZoom = fitZoom.clamp(minZoom, maxZoom);

      final vf = mapCamera.viewfinder;
      if (vf.zoom < _minAllowedZoom) {
        vf.zoom = _minAllowedZoom;
      }
      _clampCamera();
    }
  }

  // ─── Pan / Drag ─────────────────────────────────────────────
  // @override
  // void onPanUpdate(DragUpdateInfo info) {
  //   if (_scaleActive) return;

  //   final delta = info.delta.global;
  //   final viewfinder = mapCamera.viewfinder;
  //   final zoom = viewfinder.zoom;

  //   // Invert delta because dragging moves the world opposite to the finger
  //   viewfinder.position -= delta / zoom;
  //   _clampCamera();
  // }

  // ─── Mouse Wheel Zoom ───────────────────────────────────────
  @override
  void onScroll(PointerScrollInfo info) {
    final zoomDelta = -info.scrollDelta.global.y * 0.001;
    _applyZoom(zoomDelta, info.eventPosition.global);
  }

  // ─── Pinch Zoom (mobile) ────────────────────────────────────
  @override
  void onScaleStart(ScaleStartInfo info) {
    // _scaleActive = true;
    _baseZoom = mapCamera.viewfinder.zoom;
  }

  @override
  void onScaleUpdate(ScaleUpdateInfo info) {
    final viewfinder = mapCamera.viewfinder;
    final scale = info.scale.global; // Vector2

    if (!scale.isIdentity()) {
      // Pinch: recompute zoom from the gesture's start
      final newZoom = (_baseZoom * scale.y).clamp(_minAllowedZoom, maxZoom);
      viewfinder.zoom = newZoom;
    } else {
      // One-finger drag: same handling you had in onPanUpdate
      final delta = info.delta.global;
      viewfinder.position -= delta / viewfinder.zoom;
    }
    _clampCamera();
  }

  @override
  void onScaleEnd(ScaleEndInfo info) {
    // _scaleActive = false;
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
