// pubspec.yaml: dio (already required by auth.api.dart)
import 'package:dio/dio.dart';
import 'auth.api.dart'; // ApiClient, AuthException, authedApiCall

class TerritoryData {
  final int id;
  final String ownerCountryCode;
  final String ownerCountryName;
  final List<(String, int)> productionDetails;
  final List<(String, int)> buildingDetails;

  TerritoryData({
    required this.id,
    required this.ownerCountryCode,
    required this.ownerCountryName,
    required this.productionDetails,
    required this.buildingDetails,
  });

  factory TerritoryData.fromJson(Map<String, dynamic> json) => TerritoryData(
    id: json['id'] as int,
    ownerCountryCode: json['ownerCountryCode'] as String,
    ownerCountryName: json['ownerCountryName'] as String,
    productionDetails: (json['productionDetails'] as List<dynamic>)
        .map((e) => (e['type'] as String, e['level'] as int))
        .toList(),
    buildingDetails: (json['buildingDetails'] as List<dynamic>)
        .map((e) => (e['type'] as String, e['level'] as int))
        .toList(),
  );
}

class TerritoryApiException implements Exception {
  final String message;
  TerritoryApiException([this.message = 'Request failed']);
  @override
  String toString() => message;
}

/// ---------------------------------------------------------------------
/// TERRITORY API
/// ---------------------------------------------------------------------
/// Mirrors TerritoryController's routes. Every call goes through
/// [authedApiCall] so the bearer token is attached and a single silent
/// refresh-retry happens automatically on a 401.

class TerritoryApi {
  String _extractMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    if (data is Map && data['message'] is List && data['message'].isNotEmpty) {
      return data['message'].first.toString();
    }
    return e.response?.statusMessage ?? fallback;
  }

  /// GET /game/:id/territories
  Future<TerritoryData> getTerritoryData(int gameId, int territoryId) async {
    final prod = [('Money', 1)];
    final bld = [('Office', 1), ('Barracks', 1)];
    final mockReturn = TerritoryData(
      id: territoryId,
      productionDetails: prod,
      buildingDetails: bld,
      ownerCountryCode: "ch",
      ownerCountryName: "Switzerland",
    );
    return mockReturn;
  }
}
