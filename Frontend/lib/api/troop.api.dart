// Flutter API client for the /troops/:gameId endpoints.
//
// Uses the same authed request pipeline as auth.api.dart: `authedApiCall`
// attaches the current access token, and transparently refreshes it and
// retries once if the backend responds 401.
//
// Backend requirements (see troop.controller.ts / troop.service.ts):
// GET  /troops/:gameId/types                -> TroopBuildDetails[]
// GET  /troops/:gameId/poligon/:poligonId    -> Troop[]
// POST /troops/:gameId/build { territoryId, troopBuildDetailsId } -> Task

import 'package:dio/dio.dart';

import 'auth.api.dart';

/// Mirrors the backend's TroopBuildDetails entity — describes a troop
/// type (stats + build time) rather than a placed instance.
class TroopBuildDetails {
  final int id;
  final int health;
  final int buildTimeMS;
  final int attackPower;

  TroopBuildDetails({
    required this.id,
    required this.health,
    required this.buildTimeMS,
    required this.attackPower,
  });

  factory TroopBuildDetails.fromJson(Map<String, dynamic> json) {
    return TroopBuildDetails(
      id: json['id'] as int,
      health: json['health'] as int,
      buildTimeMS: json['buildTimeMS'] as int,
      attackPower: json['attackPower'] as int,
    );
  }
}

/// Mirrors the backend's Troop entity — a troop instance already
/// standing on a territory.
class Troop {
  final int id;
  final int playerId;
  final int territoryId;
  final int buildDetailsId;
  final TroopBuildDetails? buildDetails;

  Troop({
    required this.id,
    required this.playerId,
    required this.territoryId,
    required this.buildDetailsId,
    this.buildDetails,
  });

  factory Troop.fromJson(Map<String, dynamic> json) {
    return Troop(
      id: json['id'] as int,
      playerId: json['playerId'] as int,
      territoryId: json['territoryId'] as int,
      buildDetailsId: json['buildDetailsId'] as int,
      buildDetails: json['buildDetails'] != null
          ? TroopBuildDetails.fromJson(
              json['buildDetails'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

/// Mirrors the backend's Task entity — an in-progress build order that
/// will materialize into a Troop once `finishTime` passes.
class BuildTask {
  final int id;
  final int gameId;
  final int playerId;
  final int territoryId;
  final int troopBuildDetailsId;
  final int health;
  final DateTime finishTime;

  BuildTask({
    required this.id,
    required this.gameId,
    required this.playerId,
    required this.territoryId,
    required this.troopBuildDetailsId,
    required this.health,
    required this.finishTime,
  });

  factory BuildTask.fromJson(Map<String, dynamic> json) {
    return BuildTask(
      id: json['id'] as int,
      gameId: json['gameId'] as int,
      playerId: json['playerId'] as int,
      territoryId: json['territoryId'] as int,
      troopBuildDetailsId: json['troopBuildDetailsId'] as int,
      health: json['health'] as int,
      finishTime: DateTime.parse(json['finishTime'] as String),
    );
  }
}

/// Thrown for non-auth errors (400/403/404/409 etc.) so calling code can
/// show a message instead of treating everything as "not authenticated".
class TroopApiException implements Exception {
  final int? statusCode;
  final String message;
  TroopApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class TroopApi {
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

  /// GET /troops/:gameId/types
  /// All troop types available to this game (derived from its mode).
  Future<List<TroopBuildDetails>> getAvailableTroopTypes(int gameId) async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/troops/$gameId/types'),
        (response) => (response.data as List)
            .map((e) => TroopBuildDetails.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw TroopApiException(
        _extractMessage(e, 'Failed to load troop types'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// GET /troops/:gameId/poligon/:poligonId
  /// All troops currently standing on the given field.
  Future<List<Troop>> getTroopsByPoligon(int gameId, String poligonId) async {
    try {
      return await authedApiCall(
        (dio) => dio.get('/troops/$gameId/poligon/$poligonId'),
        (response) => (response.data as List)
            .map((e) => Troop.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      throw TroopApiException(
        _extractMessage(e, 'Failed to load troops for this field'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// POST /troops/:gameId/build
  /// Starts building [troopBuildDetailsId] on [territoryId]. The backend
  /// resolves the acting player from the JWT, so it isn't sent here.
  /// Throws [TroopApiException] with statusCode 403 if the player doesn't
  /// own the field, or 409 if the troop type isn't available in this
  /// game's mode.
  Future<BuildTask> createBuildTask({
    required int gameId,
    required int territoryId,
    required int troopBuildDetailsId,
  }) async {
    try {
      return await authedApiCall(
        (dio) => dio.post(
          '/troops/$gameId/build',
          data: {
            'territoryId': territoryId,
            'troopBuildDetailsId': troopBuildDetailsId,
          },
        ),
        (response) => BuildTask.fromJson(response.data as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw TroopApiException(
        _extractMessage(e, 'Failed to start build task'),
        statusCode: e.response?.statusCode,
      );
    }
  }
}
