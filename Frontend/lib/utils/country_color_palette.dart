import 'dart:math' as math;

import 'package:flutter/material.dart';

class CountryColorPalette {
  CountryColorPalette._(this._colorsByCountry);

  factory CountryColorPalette.fromCountries(Iterable<String> countries) {
    final colorsByCountry = <String, Color>{};
    final uniqueCountries =
        countries
            .map(_normalizeCountry)
            .where((country) => country.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    if (uniqueCountries.isEmpty) {
      return CountryColorPalette._(colorsByCountry);
    }

    const saturation = 0.56;
    const lightness = 0.54;
    final step = 360.0 / uniqueCountries.length;

    for (var index = 0; index < uniqueCountries.length; index++) {
      final country = uniqueCountries[index];
      final hue = (index * step) % 360.0;
      colorsByCountry[country] = HSLColor.fromAHSL(
        1.0,
        hue,
        saturation,
        lightness,
      ).toColor();
    }

    return CountryColorPalette._(colorsByCountry);
  }

  final Map<String, Color> _colorsByCountry;

  Color colorFor(String country) {
    final normalizedCountry = _normalizeCountry(country);
    if (normalizedCountry.isEmpty) {
      return const Color(0xFF5D8C48);
    }

    return _colorsByCountry.putIfAbsent(
      normalizedCountry,
      () => _colorFromCountryName(normalizedCountry),
    );
  }

  static String _normalizeCountry(String country) {
    return country.trim();
  }

  static Color _colorFromCountryName(String country) {
    final hash = _stableHash(country);
    final hue = (hash % 360).toDouble();
    return HSLColor.fromAHSL(1.0, hue, 0.56, 0.54).toColor();
  }

  static int _stableHash(String input) {
    var hash = 0;
    for (final codeUnit in input.codeUnits) {
      hash = (hash * 31 + codeUnit) & 0x7fffffff;
    }
    return hash == 0 ? math.max(1, input.length) : hash;
  }
}
