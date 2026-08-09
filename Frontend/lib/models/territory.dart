import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class TerritoryUI {
  TerritoryUI({
    required this.id,
    required this.name,
    required this.path,
    required this.boundingBox,
    required this.country,
    required this.poligonId,
    this.outerRing = const [],
    this.holes = const [],
    this.population = 0,
    this.troops = 0,
    List<Building>? buildings,
    this.ownerId,
    this.color = const Color(0xFF5D8C48),
  }) : buildings = buildings ?? [];

  final String id;
  final int poligonId;
  final String name;
  final String country;

  // Map data: built once when GeoJSON is loaded.
  final Path path;
  final Rect boundingBox;
  final List<Vector2> outerRing;
  final List<List<Vector2>> holes;

  // Game data: can change during play.
  int population;
  int troops;
  final List<Building> buildings;
  String? ownerId;
  Color color;

  bool contains(Vector2 point) {
    final offset = point.toOffset();

    return boundingBox.contains(offset) && path.contains(offset);
  }
}

class Building {
  Building({required this.type, this.level = 1});

  final String type;
  int level;
}
