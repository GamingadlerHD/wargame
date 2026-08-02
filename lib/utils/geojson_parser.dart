import 'dart:convert';
import 'package:flame/components.dart';
import '../models/geojson_models.dart';
import 'coordinate_utils.dart';

class GeoJsonParser {
  List<GeoPolygon> parse(String geoJsonString) {
    final json = jsonDecode(geoJsonString);
    final List<GeoPolygon> polygons = [];

    if (json['type'] == 'FeatureCollection') {
      for (final feature in json['features']) {
        polygons.addAll(_parseFeature(feature));
      }
    } else if (json['type'] == 'Feature') {
      polygons.addAll(_parseFeature(json));
    }

    return polygons;
  }

  List<GeoPolygon> _parseFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'];
    if (geometry == null) return [];

    final type = geometry['type'];

    if (type == 'Polygon') {
      final poly = _parsePolygon(geometry['coordinates']);
      return poly != null ? [poly] : [];
    } else if (type == 'MultiPolygon') {
      final List<GeoPolygon> result = [];
      for (final polygonCoords in geometry['coordinates']) {
        final poly = _parsePolygon(polygonCoords);
        if (poly != null) result.add(poly);
      }
      return result;
    }

    return [];
  }

  GeoPolygon? _parsePolygon(List<dynamic> rings) {
    if (rings.isEmpty) return null;

    final outerRing = _parseRing(rings[0]);
    if (outerRing.length < 3) return null;

    final holes = <List<Vector2>>[];
    for (int i = 1; i < rings.length; i++) {
      final hole = _parseRing(rings[i]);
      if (hole.length >= 3) holes.add(hole);
    }

    return GeoPolygon(outerRing: outerRing, holes: holes);
  }

  List<Vector2> _parseRing(List<dynamic> coordinates) {
    return coordinates.map((c) {
      final lng = (c[0] as num).toDouble();
      final lat = (c[1] as num).toDouble();
      return CoordinateUtils.latLngToGame(LatLng(lat, lng));
    }).toList();
  }
}
