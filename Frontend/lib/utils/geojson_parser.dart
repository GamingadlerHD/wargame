import 'dart:convert';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:wargame/api/game.api.dart' hide Territory;
import 'package:wargame/utils/convertUtils.dart';
import '../models/territory.dart';
import 'coordinate_utils.dart';
import '../models/geojson_models.dart';

class ParsedGeoJson {
  ParsedGeoJson({required this.territories, required this.countryPalette});

  final List<TerritoryUI> territories;
  final List<Country> countryPalette;
}

class GeoJsonParser {
  ParsedGeoJson parse(String geoJsonString, List<Country> countryPalette) {
    final json = jsonDecode(geoJsonString) as Map<String, dynamic>;
    final territories = <TerritoryUI>[];
    final countries = <String>{};

    if (json['type'] == 'FeatureCollection') {
      for (final feature in json['features'] as List<dynamic>) {
        final parsedFeature = _parseFeature(feature as Map<String, dynamic>);
        countries.addAll(parsedFeature.countries);
        territories.addAll(parsedFeature.territories);
      }
    } else if (json['type'] == 'Feature') {
      final parsedFeature = _parseFeature(json);
      countries.addAll(parsedFeature.countries);
      territories.addAll(parsedFeature.territories);
    }

    for (final territory in territories) {
      final hexColor = countryPalette
          .firstWhere((c) => c.name == territory.country)
          .color;
      territory.color = hexToColor(hexColor);
    }

    return ParsedGeoJson(
      territories: territories,
      countryPalette: countryPalette,
    );
  }

  _ParsedFeature _parseFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    if (geometry == null) {
      return const _ParsedFeature(territories: [], countries: {});
    }

    final properties = (feature['properties'] as Map<String, dynamic>?) ?? {};

    final id = feature['id'].toString();

    final name = properties['NAME']?.toString() ?? id;

    final country = _normalizeCountry(
      properties['COUNTRY']?.toString(),
      name,
      id,
    );
    final countries = <String>{country};

    final coordinates = geometry['coordinates'] as List<dynamic>;
    final type = geometry['type'];

    if (type == 'Polygon') {
      final territory = _parsePolygon(
        coordinates,
        id: id,
        poligonId: int.parse(id),
        name: name,
        country: country,
      );
      return territory == null
          ? _ParsedFeature(territories: const [], countries: countries)
          : _ParsedFeature(territories: [territory], countries: countries);
    }

    if (type == 'MultiPolygon') {
      final result = <TerritoryUI>[];

      for (var i = 0; i < coordinates.length; i++) {
        final territory = _parsePolygon(
          coordinates[i] as List<dynamic>,
          // A multipolygon needs unique IDs for every separated island.
          id: '${id}_$i',
          poligonId: i,
          name: name,
          country: country,
        );

        if (territory != null) {
          result.add(territory);
        }
      }

      return _ParsedFeature(territories: result, countries: countries);
    }

    return _ParsedFeature(territories: const [], countries: countries);
  }

  String _normalizeCountry(String? country, String name, String id) {
    final normalized = country?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      return normalized;
    }

    if (name.trim().isNotEmpty) {
      return name;
    }

    return id;
  }

  TerritoryUI? _parsePolygon(
    List<dynamic> rings, {
    required String id,
    required int poligonId,
    required String name,
    required String country,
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

    return TerritoryUI(
      id: id,
      poligonId: poligonId,
      name: name,
      country: country,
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

class _ParsedFeature {
  const _ParsedFeature({required this.territories, required this.countries});

  final List<TerritoryUI> territories;
  final Set<String> countries;
}
