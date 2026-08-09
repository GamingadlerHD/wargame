// pubspec.yaml: dio (already required by auth.api.dart)
import 'package:dio/dio.dart';
import 'auth.api.dart'; // ApiClient, AuthException, authedApiCall

class TerritoryData {
  final int id;
  final String ownerCountryCode;
  final String ownerCountryName;
  final bool isOwner;
  final List<(String, int)> productionDetails;
  final List<(String, int)> buildingDetails;

  TerritoryData({
    required this.id,
    required this.ownerCountryCode,
    required this.ownerCountryName,
    required this.isOwner,
    required this.productionDetails,
    required this.buildingDetails,
  });

  factory TerritoryData.fromJson(Map<String, dynamic> json) => TerritoryData(
    id: json['id'] as int,
    ownerCountryCode: json['ownerCountryCode'] as String,
    ownerCountryName: json['ownerCountryName'] as String,
    isOwner: json['isOwner'] as bool,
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

  Future<TerritoryData> getTerritoryData(int gameId, int territoryId) async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/territory/${gameId}/${territoryId}'),
        (response) =>
            TerritoryData.fromJson(response.data as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw TerritoryApiException(
        _extractMessage(e, 'Failed to load territory data'),
      );
    }
  }
}
