import 'dart:convert';
import 'dart:ui';
import 'package:flame/components.dart';
import '../models/territory.dart';
import 'coordinate_utils.dart';
import '../models/geojson_models.dart';

class GeoJsonParser {
  List<Territory> parse(String geoJsonString) {
    final json = jsonDecode(geoJsonString) as Map<String, dynamic>;
    final territories = <Territory>[];

    if (json['type'] == 'FeatureCollection') {
      for (final feature in json['features'] as List<dynamic>) {
        territories.addAll(_parseFeature(feature as Map<String, dynamic>));
      }
    } else if (json['type'] == 'Feature') {
      territories.addAll(_parseFeature(json));
    }

    return territories;
  }

  List<Territory> _parseFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) return [];

    final properties = (feature['properties'] as Map<String, dynamic>?) ?? {};

    final id =
        (feature['id'] ??
                properties['ISO_A3'] ??
                properties['iso_a3'] ??
                properties['NAME'] ??
                properties['name'] ??
                'unknown')
            .toString();

    final name =
        (properties['NAME'] ?? properties['ADMIN'] ?? properties['name'] ?? id)
            .toString();

    final coordinates = geometry['coordinates'] as List<dynamic>;
    final type = geometry['type'];

    if (type == 'Polygon') {
      final territory = _parsePolygon(coordinates, id: id, name: name);
      return territory == null ? [] : [territory];
    }

    if (type == 'MultiPolygon') {
      final result = <Territory>[];

      for (var i = 0; i < coordinates.length; i++) {
        final territory = _parsePolygon(
          coordinates[i] as List<dynamic>,
          // A multipolygon needs unique IDs for every separated island.
          id: '${id}_$i',
          name: name,
        );

        if (territory != null) {
          result.add(territory);
        }
      }

      return result;
    }

    return [];
  }

  Territory? _parsePolygon(
    List<dynamic> rings, {
    required String id,
    required String name,
  }) {
    if (rings.isEmpty) return null;

    final outerRing = _parseRing(rings.first as List<dynamic>);
    if (outerRing.length < 3) return null;

    final holes = <List<Vector2>>[];

    for (final ring in rings.skip(1)) {
      final hole = _parseRing(ring as List<dynamic>);
      if (hole.length >= 3) {
        holes.add(hole);
      }
    }

    final path = Path()
      ..addPolygon(outerRing.map((point) => point.toOffset()).toList(), true);

    for (final hole in holes) {
      path.addPolygon(hole.map((point) => point.toOffset()).toList(), true);
    }

    final bounds = path.getBounds();

    return Territory(
      id: id,
      name: name,
      outerRing: outerRing,
      holes: holes,
      path: path,
      boundingBox: bounds,
      population: 100000,
      troops: 0,
    );
  }

  List<Vector2> _parseRing(List<dynamic> coordinates) {
    return coordinates.map((coordinate) {
      final pair = coordinate as List<dynamic>;

      return CoordinateUtils.latLngToGame(
        LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble()),
      );
    }).toList();
  }
}
